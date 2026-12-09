import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lean_assistant/app/di/injection.dart';
import 'package:lean_assistant/app/router/app_router.dart';
import 'package:lean_assistant/core/error/failure_message.dart';
import 'package:lean_assistant/core/forms/submit_state.dart';
import 'package:lean_assistant/core/l10n/l10n.dart';
import 'package:lean_assistant/core/offline/sync_banner.dart';
import 'package:lean_assistant/core/widgets/loading_view.dart';
import 'package:lean_assistant/core/widgets/primary_button.dart';
import 'package:lean_assistant/core/widgets/scroll_into_view.dart';
import 'package:lean_assistant/features/andon/domain/downtime_reason.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/downtime_sync_state.dart';
import 'package:lean_assistant/features/andon/domain/line_machine.dart';
import 'package:lean_assistant/features/andon/domain/reported_downtime.dart';
import 'package:lean_assistant/features/andon/presentation/active_downtimes_state.dart';
import 'package:lean_assistant/features/andon/presentation/andon_button.dart';
import 'package:lean_assistant/features/andon/presentation/andon_labels.dart';
import 'package:lean_assistant/features/andon/presentation/report_downtime_cubit.dart';
import 'package:lean_assistant/features/andon/presentation/report_downtime_state.dart';
import 'package:lean_assistant/features/auth/presentation/auth_bloc.dart';
import 'package:lean_assistant/features/auth/presentation/auth_state.dart';

/// Reporting a downtime: the machine, the reason, an optional note.
/// Below the form, the user's latest reports and how far each has got.
class ReportDowntimePage extends StatelessWidget {
  const ReportDowntimePage({super.key, this.highlightId});

  /// The server's id of the downtime a tapped notification was about:
  /// its report stands out.
  final String? highlightId;

  @override
  Widget build(BuildContext context) {
    final userId = switch (context.watch<AuthBloc>().state) {
      AuthSignedIn(:final user) => user.id,
      _ => null,
    };

    // Null only for a moment after signing out, before the router moves on.
    if (userId == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.reportTitle)),
        body: const LoadingView(),
      );
    }

    return BlocProvider<ReportDowntimeCubit>(
      create: (_) => getIt<ReportDowntimeCubit>()..watch(userId),
      child: _ReportView(userId: userId, highlightId: highlightId),
    );
  }
}

class _ReportView extends StatefulWidget {
  const _ReportView({required this.userId, this.highlightId});

  final String userId;

  /// The server's id of the downtime a tapped notification was about.
  final String? highlightId;

  @override
  State<_ReportView> createState() => _ReportViewState();
}

class _ReportViewState extends State<_ReportView> {
  final TextEditingController _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _chooseMachine() async {
    final cubit = context.read<ReportDowntimeCubit>();

    final machine = await context.push<LineMachine>(AppRoutes.reportMachine);
    if (machine != null) cubit.chooseMachine(machine);
  }

  Future<void> _cancel(ReportedDowntime report) async {
    // Read everything that needs the context before waiting.
    final cubit = context.read<ReportDowntimeCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.reportCancelTitle),
        content: Text(l10n.reportCancelMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.reportCancelConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final message = switch (await cubit.cancel(
      report,
      reason: l10n.reportCancelReason,
    )) {
      ActionDone() => l10n.reportCancelDone,
      ActionNoLongerPossible() ||
      ActionTakenByOther() => l10n.reportCancelTooLate,
      ActionFailed(:final failure) => failure.message(l10n),
      ActionIgnored() => null,
    };

    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final cubit = context.read<ReportDowntimeCubit>();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.reportTitle)),
      body: BlocConsumer<ReportDowntimeCubit, ReportDowntimeState>(
        listenWhen: (previous, current) => previous.submit != current.submit,
        listener: (context, state) {
          final message = switch (state.submit) {
            SubmitSucceeded() => l10n.reportSaved,
            SubmitFailed(:final failure) => failure.message(l10n),
            _ => null,
          };
          if (state.submit is SubmitSucceeded) _note.clear();
          if (message != null) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(message)));
          }
        },
        builder: (context, state) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SyncBanner(userId: widget.userId),
              _MachineChoice(machine: state.machine, onChoose: _chooseMachine),
              const SizedBox(height: 24),
              Text(l10n.reportReasonLabel, style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              _ReasonGrid(selected: state.reason, onSelect: cubit.chooseReason),
              const SizedBox(height: 16),
              TextField(
                controller: _note,
                minLines: 1,
                maxLines: 3,
                // The server's limit (Downtime.DescriptionMaxLength).
                maxLength: 1000,
                decoration: InputDecoration(labelText: l10n.reportDescription),
              ),
              const SizedBox(height: 8),
              PrimaryButton(
                label: l10n.reportSubmit,
                isLoading: state.submit is SubmitInProgress,
                onPressed: state.canSubmit
                    ? () => cubit.submit(
                        userId: widget.userId,
                        description: _note.text,
                      )
                    : null,
              ),
              const SizedBox(height: 32),
              Text(l10n.reportRecent, style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              if (state.reports.isEmpty)
                Text(l10n.reportNoRecent)
              else
                for (final report in state.reports)
                  _ReportTile(
                    report,
                    highlighted:
                        report.serverId != null &&
                        report.serverId == widget.highlightId,
                    cancelling: state.cancelling.contains(report.localId),
                    onCancel: () => _cancel(report),
                  ),
            ],
          );
        },
      ),
    );
  }
}

/// A big button while no machine is chosen; the chosen machine afterwards.
class _MachineChoice extends StatelessWidget {
  const _MachineChoice({required this.machine, required this.onChoose});

  final LineMachine? machine;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final chosen = machine;

    if (chosen == null) {
      return AndonButton(
        icon: Icons.qr_code_scanner,
        label: l10n.reportChooseMachine,
        onPressed: onChoose,
      );
    }

    return Card(
      child: ListTile(
        leading: const Icon(Icons.precision_manufacturing_outlined, size: 32),
        title: Text(chosen.name),
        subtitle: Text(chosen.code),
        trailing: TextButton(
          onPressed: onChoose,
          child: Text(l10n.reportChangeMachine),
        ),
      ),
    );
  }
}

/// The four reasons, two by two.
class _ReasonGrid extends StatelessWidget {
  const _ReasonGrid({required this.selected, required this.onSelect});

  final DowntimeReason? selected;
  final ValueChanged<DowntimeReason> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const reasons = DowntimeReason.values;

    Widget button(DowntimeReason reason) => Expanded(
      child: AndonButton(
        icon: reason.icon,
        label: reason.label(l10n),
        selected: reason == selected,
        onPressed: () => onSelect(reason),
      ),
    );

    return Column(
      children: [
        for (var i = 0; i < reasons.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 12),
          Row(
            children: [
              button(reasons[i]),
              const SizedBox(width: 12),
              if (i + 1 < reasons.length)
                button(reasons[i + 1])
              else
                const Spacer(),
            ],
          ),
        ],
      ],
    );
  }
}

/// One report: the machine, the reason and time, how far it has got,
/// and a way to cancel it while that is still possible.
class _ReportTile extends StatelessWidget {
  const _ReportTile(
    this.report, {
    required this.cancelling,
    required this.onCancel,
    this.highlighted = false,
  });

  final ReportedDowntime report;

  /// The report a tapped notification was about: a tinted background.
  final bool highlighted;

  /// A cancel for this report is on its way.
  final bool cancelling;
  final VoidCallback onCancel;

  /// Reached the server and nobody has taken it: the server still allows a cancel.
  bool get _canCancel =>
      report.serverId != null &&
      report.syncState == DowntimeSyncState.accepted &&
      report.status == DowntimeStatus.open;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(report.openedAt.toLocal()));
    final rejection = report.rejection;

    // Where the downtime stands once the server has it; before that,
    // how far the report got on its way.
    final (stateIcon, stateText, stateColor) = switch (report) {
      ReportedDowntime(status: DowntimeStatus.cancelled) => (
        Icons.cancel_outlined,
        l10n.reportCancelled,
        colors.onSurfaceVariant,
      ),
      ReportedDowntime(status: DowntimeStatus.inProgress) => (
        Icons.engineering_outlined,
        l10n.reportInProgress,
        colors.onSurfaceVariant,
      ),
      ReportedDowntime(status: DowntimeStatus.resolved) => (
        Icons.check_circle_outline,
        l10n.reportResolved,
        colors.primary,
      ),
      ReportedDowntime(syncState: DowntimeSyncState.rejected) => (
        report.syncState.icon,
        report.syncState.label(l10n),
        colors.error,
      ),
      _ => (
        report.syncState.icon,
        report.syncState.label(l10n),
        colors.onSurfaceVariant,
      ),
    };

    final tile = ListTile(
      selected: highlighted,
      selectedTileColor: colors.primaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: highlighted
          ? const EdgeInsets.symmetric(horizontal: 12)
          : EdgeInsets.zero,
      leading: Icon(report.reason.icon),
      title: Text(report.machineName),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${report.reason.label(l10n)} · $time'),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(stateIcon, size: 16, color: stateColor),
              const SizedBox(width: 4),
              Flexible(
                child: Text(stateText, style: TextStyle(color: stateColor)),
              ),
            ],
          ),
          if (rejection != null)
            Text(rejection.label(l10n), style: TextStyle(color: colors.error)),
        ],
      ),
      trailing: !_canCancel
          ? null
          : cancelling
          ? const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : TextButton(onPressed: onCancel, child: Text(l10n.reportCancel)),
    );

    // Below the form: scrolled to, so the user sees the report it was about.
    return highlighted ? ScrollIntoView(child: tile) : tile;
  }
}
