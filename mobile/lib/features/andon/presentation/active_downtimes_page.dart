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
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/plant_machine.dart';
import 'package:lean_assistant/features/andon/presentation/active_downtimes_cubit.dart';
import 'package:lean_assistant/features/andon/presentation/active_downtimes_state.dart';
import 'package:lean_assistant/features/andon/presentation/andon_colors.dart';
import 'package:lean_assistant/features/andon/presentation/andon_labels.dart';
import 'package:lean_assistant/features/andon/presentation/downtime_urgency.dart';
import 'package:lean_assistant/features/auth/presentation/auth_bloc.dart';
import 'package:lean_assistant/features/auth/presentation/auth_state.dart';

/// The plant's active downtimes, the one waiting longest first.
class ActiveDowntimesPage extends StatelessWidget {
  const ActiveDowntimesPage({super.key});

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
      child: _ActiveView(userId: user.id, factoryId: factoryId),
    );
  }
}

class _ActiveView extends StatefulWidget {
  const _ActiveView({required this.userId, required this.factoryId});

  final String userId;
  final String factoryId;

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
                    SyncBanner(userId: widget.userId),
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
  });

  final Downtime downtime;
  final PlantMachine? machine;
  final DateTime now;
  final String userId;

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

    final status = switch (downtime) {
      Downtime(status: DowntimeStatus.open) => l10n.activeWaiting,
      Downtime(:final technicianId) when technicianId == userId =>
        l10n.activeTakenByYou,
      _ => l10n.activeTakenByOther,
    };

    final textStyle = TextStyle(color: foreground);

    return Card(
      color: background,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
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
      ),
    );
  }
}
