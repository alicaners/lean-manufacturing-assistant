import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lean_assistant/app/di/injection.dart';
import 'package:lean_assistant/core/error/failure_message.dart';
import 'package:lean_assistant/core/l10n/l10n.dart';
import 'package:lean_assistant/core/offline/sync_banner.dart';
import 'package:lean_assistant/core/widgets/empty_view.dart';
import 'package:lean_assistant/core/widgets/error_view.dart';
import 'package:lean_assistant/core/widgets/loading_view.dart';
import 'package:lean_assistant/core/widgets/scroll_into_view.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/plant_machine.dart';
import 'package:lean_assistant/features/andon/presentation/active_downtimes_cubit.dart';
import 'package:lean_assistant/features/andon/presentation/active_downtimes_state.dart';
import 'package:lean_assistant/features/andon/presentation/andon_colors.dart';
import 'package:lean_assistant/features/andon/presentation/andon_labels.dart';
import 'package:lean_assistant/features/andon/presentation/downtime_urgency.dart';
import 'package:lean_assistant/features/auth/domain/permission.dart';
import 'package:lean_assistant/features/auth/presentation/auth_bloc.dart';
import 'package:lean_assistant/features/auth/presentation/auth_state.dart';

/// The plant's active downtimes, the one waiting longest first.
/// Technicians take and resolve them here; supervisors and managers only
/// follow them.
class ActiveDowntimesPage extends StatelessWidget {
  const ActiveDowntimesPage({super.key, this.highlightId});

  /// The downtime a tapped notification was about: its card stands out.
  final String? highlightId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = switch (context.watch<AuthBloc>().state) {
      AuthSignedIn(:final user) => user,
      _ => null,
    };

    // Null only for a moment after signing out, before the router moves on.
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.activeTitle)),
        body: const LoadingView(),
      );
    }

    final factoryId = user.factoryId;
    if (factoryId == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.activeTitle)),
        body: EmptyView(
          message: l10n.activeNoPlant,
          icon: Icons.factory_outlined,
        ),
      );
    }

    return BlocProvider<ActiveDowntimesCubit>(
      create: (_) => getIt<ActiveDowntimesCubit>()..load(factoryId),
      child: _ActiveView(
        userId: user.id,
        factoryId: factoryId,
        canAct: user.role.can(Permission.resolveDowntime),
        highlightId: highlightId,
      ),
    );
  }
}

class _ActiveView extends StatefulWidget {
  const _ActiveView({
    required this.userId,
    required this.factoryId,
    required this.canAct,
    this.highlightId,
  });

  final String userId;
  final String factoryId;

  /// Whether this user takes and resolves downtimes, or only follows them.
  final bool canAct;

  /// The downtime a tapped notification was about.
  final String? highlightId;

  @override
  State<_ActiveView> createState() => _ActiveViewState();
}

class _ActiveViewState extends State<_ActiveView> {
  DateTime _now = DateTime.now().toUtc();
  late final Timer _ticker;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // One clock for the whole list: every card counts in step.
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() => _now = DateTime.now().toUtc()),
    );
    // A phone in a pocket may have been cut off from the hub: ask again on return.
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(context.read<ActiveDowntimesCubit>().refresh()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _ticker.cancel();
    super.dispose();
  }

  Future<void> _take(Downtime downtime) {
    final cubit = context.read<ActiveDowntimesCubit>();
    return _tell(
      cubit.take(downtime.id, userId: widget.userId),
      done: context.l10n.activeTaken,
    );
  }

  Future<void> _resolve(Downtime downtime) async {
    final cubit = context.read<ActiveDowntimesCubit>();
    final done = context.l10n.activeResolved;

    final note = await showDialog<String>(
      context: context,
      builder: (_) => const _ResolveDialog(),
    );
    // Null: the technician closed the dialog without resolving.
    if (note == null || !mounted) return;

    final trimmed = note.trim();
    await _tell(
      cubit.resolve(
        downtime.id,
        userId: widget.userId,
        note: trimmed.isEmpty ? null : trimmed,
      ),
      done: done,
    );
  }

  /// Waits for the action and says how it went.
  Future<void> _tell(
    Future<DowntimeActionOutcome> action, {
    required String done,
  }) async {
    // Read everything that needs the context before waiting.
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;

    final message = switch (await action) {
      ActionDone() => done,
      ActionTakenByOther() => l10n.activeTakenByOtherNow,
      ActionNoLongerPossible() => l10n.activeNoLongerOpen,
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
    final cubit = context.read<ActiveDowntimesCubit>();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.activeTitle)),
      body: BlocBuilder<ActiveDowntimesCubit, ActiveDowntimesState>(
        builder: (context, state) {
          switch (state.status) {
            case ActiveDowntimesStatus.loading:
              return const LoadingView();
            case ActiveDowntimesStatus.failed:
              return ErrorView(
                message: state.failure?.message(l10n),
                onRetry: () => cubit.load(widget.factoryId),
              );
            case ActiveDowntimesStatus.ready:
              return RefreshIndicator(
                onRefresh: cubit.refresh,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  // Pulling down refreshes also when the list is short or empty.
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SyncBanner(
                      userId: widget.userId,
                      // Taking and closing are not kept for later: say so.
                      offlineMessage: widget.canAct
                          ? l10n.activeOffline
                          : l10n.syncOfflineNothingKept,
                    ),
                    if (state.downtimes.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 48),
                        child: Text(
                          l10n.activeEmpty,
                          textAlign: TextAlign.center,
                        ),
                      )
                    else
                      for (final downtime in state.downtimes)
                        _DowntimeCard(
                          downtime: downtime,
                          machine: state.machines[downtime.machineId],
                          now: _now,
                          userId: widget.userId,
                          canAct: widget.canAct,
                          highlighted: downtime.id == widget.highlightId,
                          busy: state.busy.contains(downtime.id),
                          onTake: () => unawaited(_take(downtime)),
                          onResolve: () => unawaited(_resolve(downtime)),
                        ),
                  ],
                ),
              );
          }
        },
      ),
    );
  }
}

class _DowntimeCard extends StatelessWidget {
  const _DowntimeCard({
    required this.downtime,
    required this.machine,
    required this.now,
    required this.userId,
    required this.canAct,
    required this.highlighted,
    required this.busy,
    required this.onTake,
    required this.onResolve,
  });

  final Downtime downtime;
  final PlantMachine? machine;
  final DateTime now;
  final String userId;

  /// Whether this user takes and resolves downtimes, or only follows them.
  final bool canAct;

  /// The downtime a tapped notification was about: a thick outline.
  final bool highlighted;

  /// A take or resolve for this downtime is on its way.
  final bool busy;
  final VoidCallback onTake;
  final VoidCallback onResolve;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final machine = this.machine;
    final description = downtime.description;

    final (background, foreground) = switch (urgencyOf(downtime, now)) {
      DowntimeUrgency.urgent => (
        colors.errorContainer,
        colors.onErrorContainer,
      ),
      // Amber, not the theme's tertiary colour: on the shop floor amber means "hurry".
      DowntimeUrgency.warning => AndonColors.warning(theme.brightness),
      DowntimeUrgency.normal => (
        colors.surfaceContainerHighest,
        colors.onSurface,
      ),
    };

    final takenByMe = downtime.technicianId == userId;
    final status = switch (downtime) {
      Downtime(status: DowntimeStatus.open) => l10n.activeWaiting,
      _ when takenByMe => l10n.activeTakenByYou,
      _ => l10n.activeTakenByOther,
    };

    // What this technician can do with it: take an open one, resolve their own.
    // Supervisors and managers only follow the list: no buttons.
    final action = switch (downtime.status) {
      _ when !canAct => null,
      DowntimeStatus.open => (l10n.activeTake, Icons.pan_tool_outlined, onTake),
      DowntimeStatus.inProgress when takenByMe => (
        l10n.activeResolve,
        Icons.check_circle_outline,
        onResolve,
      ),
      _ => null,
    };

    final textStyle = TextStyle(color: foreground);

    final card = Card(
      color: background,
      margin: const EdgeInsets.only(bottom: 12),
      shape: highlighted
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: colors.primary, width: 3),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(downtime.reason.icon, size: 36, color: foreground),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        machine?.name ?? l10n.activeUnknownMachine,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: foreground,
                        ),
                      ),
                      Text(
                        [
                          if (machine != null) machine.lineName,
                          downtime.reason.label(l10n),
                        ].join(' · '),
                        style: textStyle,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        status,
                        style: textStyle.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (description != null) ...[
                        const SizedBox(height: 4),
                        Text(description, style: textStyle),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formatElapsed(now.difference(downtime.openedAt), l10n),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: foreground,
                    // Digits of equal width: the counter does not jiggle as it runs.
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            if (action case (final label, final icon, final onPressed)) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                // Waits while the request is on its way: no second tap, no second request.
                onPressed: busy ? null : onPressed,
                icon: busy
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Icon(icon),
                label: Text(label),
                // Big enough to press with a work glove.
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    // The card a notification pointed at: scrolled to, in case the list is long.
    return highlighted ? ScrollIntoView(child: card) : card;
  }
}

/// Asks for an optional note before closing a downtime.
/// Closes with the note (maybe empty) to resolve, or with nothing to go back.
class _ResolveDialog extends StatefulWidget {
  const _ResolveDialog();

  @override
  State<_ResolveDialog> createState() => _ResolveDialogState();
}

class _ResolveDialogState extends State<_ResolveDialog> {
  final TextEditingController _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AlertDialog(
      title: Text(l10n.activeResolveTitle),
      content: TextField(
        controller: _note,
        autofocus: true,
        minLines: 1,
        maxLines: 3,
        maxLength: 1000,
        decoration: InputDecoration(labelText: l10n.activeResolveNote),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_note.text),
          child: Text(l10n.activeResolveConfirm),
        ),
      ],
    );
  }
}
