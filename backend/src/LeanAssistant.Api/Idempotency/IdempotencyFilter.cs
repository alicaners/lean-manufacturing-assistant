using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using LeanAssistant.Application.Abstractions;
using LeanAssistant.Infrastructure.Idempotency;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;
using Microsoft.AspNetCore.Mvc.Infrastructure;
using Microsoft.Extensions.Options;

namespace LeanAssistant.Api.Idempotency;

/// <summary>
/// Runs a write at most once per Idempotency-Key: a repeated request gets the first answer again
/// instead of doing the work twice. The header is optional, so older app versions keep working.
/// </summary>
public sealed class IdempotencyFilter(
    IdempotencyStore store,
    ICurrentUser currentUser,
    ProblemDetailsFactory problemDetailsFactory,
    IOptions<JsonOptions> jsonOptions) : IAsyncActionFilter
{
    public const string HeaderName = "Idempotency-Key";
    public const string ReplayedHeaderName = "Idempotent-Replayed";

    public async Task OnActionExecutionAsync(ActionExecutingContext context, ActionExecutionDelegate next)
    {
        var httpContext = context.HttpContext;

        if (!httpContext.Request.Headers.TryGetValue(HeaderName, out var values))
        {
            await next();
            return;
        }

        var key = values.ToString();
        if (key.Length is 0 or > IdempotencyRecord.KeyMaxLength || key.Any(char.IsControl) || values.Count > 1)
        {
            context.Result = Problem(context, StatusCodes.Status400BadRequest,
                $"The {HeaderName} header must be one value of 1 to {IdempotencyRecord.KeyMaxLength} characters.");
            return;
        }

        var userId = currentUser.UserId
            ?? throw new InvalidOperationException("Idempotent endpoints require a signed-in user.");

        var begin = await store.BeginAsync(userId, key, Fingerprint(context), httpContext.RequestAborted);
        switch (begin.Outcome)
        {
            case IdempotencyOutcome.Replay:
                httpContext.Response.Headers[ReplayedHeaderName] = "true";
                context.Result = ReplayOf(begin.Record!);
                return;

            case IdempotencyOutcome.Mismatch:
                context.Result = Problem(context, StatusCodes.Status422UnprocessableEntity,
                    $"This {HeaderName} was already used for a different request.");
                return;

            case IdempotencyOutcome.InProgress:
                context.Result = Problem(context, StatusCodes.Status409Conflict,
                    $"A request with this {HeaderName} is still being processed. Try again shortly.");
                return;
        }

        var executed = await next();
        var recordId = begin.Record!.Id;

        // Stored even if the app has gone away meanwhile: it will ask again with the same key.
        switch (executed)
        {
            case { Exception: not null, ExceptionHandled: false }:
                await store.AbandonAsync(recordId, CancellationToken.None);
                break;

            case { Result: ObjectResult { StatusCode: null or < 500 } result }:
                await store.CompleteAsync(
                    recordId,
                    result.StatusCode ?? StatusCodes.Status200OK,
                    result.Value is ProblemDetails ? "application/problem+json" : "application/json",
                    JsonSerializer.Serialize(result.Value, result.Value?.GetType() ?? typeof(object), jsonOptions.Value.JsonSerializerOptions),
                    CancellationToken.None);
                break;

            case { Result: IStatusCodeActionResult { StatusCode: < 500 } statusOnly }:
                // E.g. 404 or 204: no body of our own to keep.
                await store.CompleteAsync(recordId, statusOnly.StatusCode.Value, null, null, CancellationToken.None);
                break;

            default:
                await store.AbandonAsync(recordId, CancellationToken.None);
                break;
        }
    }

    private static IActionResult ReplayOf(IdempotencyRecord record) =>
        record.ResponseBody is null
            ? new StatusCodeResult(record.StatusCode!.Value)
            : new ContentResult
            {
                StatusCode = record.StatusCode,
                ContentType = record.ContentType,
                Content = record.ResponseBody
            };

    /// <summary>SHA-256 of the method, the address and the arguments: the same key must mean the same request.</summary>
    private static string Fingerprint(ActionExecutingContext context)
    {
        var arguments = context.ActionArguments
            .Where(argument => argument.Value is not CancellationToken)
            .OrderBy(argument => argument.Key, StringComparer.Ordinal)
            .ToDictionary(argument => argument.Key, argument => argument.Value);

        var request = context.HttpContext.Request;
        var text = $"{request.Method} {request.Path}\n{JsonSerializer.Serialize(arguments)}";

        return Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(text)));
    }

    private ObjectResult Problem(ActionExecutingContext context, int statusCode, string title) =>
        new(problemDetailsFactory.CreateProblemDetails(context.HttpContext, statusCode, title))
        {
            StatusCode = statusCode
        };
}