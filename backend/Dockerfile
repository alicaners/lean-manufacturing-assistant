# ---------- Stage 1: build ----------
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src

# Copy only project files first, so NuGet restore is cached
# and re-runs only when dependencies change.
COPY Directory.Build.props global.json dotnet-tools.json ./
COPY src/LeanAssistant.Domain/LeanAssistant.Domain.csproj src/LeanAssistant.Domain/
COPY src/LeanAssistant.Application/LeanAssistant.Application.csproj src/LeanAssistant.Application/
COPY src/LeanAssistant.Infrastructure/LeanAssistant.Infrastructure.csproj src/LeanAssistant.Infrastructure/
COPY src/LeanAssistant.Api/LeanAssistant.Api.csproj src/LeanAssistant.Api/
RUN dotnet restore src/LeanAssistant.Api/LeanAssistant.Api.csproj \
    && dotnet tool restore

# Copy the source code and publish a release build.
COPY src/ src/
RUN dotnet publish src/LeanAssistant.Api/LeanAssistant.Api.csproj \
    --configuration Release \
    --no-restore \
    --output /app/publish

# ---------- Stage 2: migrations bundle ----------
# Packs every EF Core migration into one executable (efbundle).
# Creating the bundle starts the API's host once to find AppDbContext, and the
# host refuses to start without connection strings. Nothing connects here, so
# placeholders are enough; the real values come from the environment at runtime.
FROM build AS migrations-build
RUN ConnectionStrings__Database="Host=placeholder;Database=placeholder" \
    ConnectionStrings__Redis="placeholder:6379" \
    dotnet ef migrations bundle \
    --project src/LeanAssistant.Infrastructure \
    --startup-project src/LeanAssistant.Api \
    --configuration Release \
    --output /app/efbundle

# ---------- Stage 3: migrator ----------
# Build with: docker build --target migrator ...
# Applies pending migrations, then exits. Deployments run it before the API.
FROM mcr.microsoft.com/dotnet/aspnet:10.0 AS migrator
WORKDIR /app

COPY --from=migrations-build /app/efbundle .

USER $APP_UID

ENTRYPOINT ["./efbundle"]

# ---------- Stage 4: runtime (default target) ----------
FROM mcr.microsoft.com/dotnet/aspnet:10.0 AS runtime
WORKDIR /app

COPY --from=build /app/publish .

# Run as the built-in non-root user, never as root.
USER $APP_UID

EXPOSE 8080
ENTRYPOINT ["dotnet", "LeanAssistant.Api.dll"]