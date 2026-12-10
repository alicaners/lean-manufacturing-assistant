import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lean_assistant/app/di/injection.dart';
import 'package:lean_assistant/core/l10n/l10n.dart';
import 'package:lean_assistant/core/widgets/empty_view.dart';
import 'package:lean_assistant/features/andon/domain/downtime_history_filter.dart';
import 'package:lean_assistant/features/andon/domain/plant_machine.dart';
import 'package:lean_assistant/features/andon/presentation/downtime_history_cubit.dart';
import 'package:lean_assistant/features/andon/presentation/downtime_history_page.dart';
import 'package:lean_assistant/features/andon/presentation/downtime_history_state.dart';
import 'package:lean_assistant/features/andon/presentation/repair_time_cubit.dart';
import 'package:lean_assistant/features/auth/domain/permission.dart';
import 'package:lean_assistant/features/auth/presentation/auth_bloc.dart';
import 'package:lean_assistant/features/auth/presentation/auth_state.dart';

/// One machine: its downtimes and, for supervisors and managers, how long
/// its repairs take on average (MTTR) over the chosen period.
class MachineDetailPage extends StatelessWidget {
  const MachineDetailPage({super.key, required this.machineId});

  final String machineId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = switch (context.watch<AuthBloc>().state) {
      AuthSignedIn(:final user) => user,
      _ => null,
    };
    final factoryId = user?.factoryId;

    if (user == null || factoryId == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.machineTitle)),
        body: EmptyView(
          message: l10n.activeNoPlant,
          icon: Icons.factory_outlined,
        ),
      );
    }

    // The server gives the MTTR only to those who follow the plant's figures.
    final showsMttr = user.role.can(Permission.viewDashboard);

    return MultiBlocProvider(
      providers: [
        BlocProvider<DowntimeHistoryCubit>(
          create: (_) =>
              getIt<DowntimeHistoryCubit>()
                ..start(factoryId, machineId: machineId),
        ),
        if (showsMttr)
          BlocProvider<RepairTimeCubit>(
            create: (_) =>
                getIt<RepairTimeCubit>()
                  ..load(machineId, const DowntimeHistoryFilter().period),
          ),
      ],
      child: _MachineView(machineId: machineId, showsMttr: showsMttr),
    );
  }
}

class _MachineView extends StatelessWidget {
  const _MachineView({required this.machineId, required this.showsMttr});

  final String machineId;
  final bool showsMttr;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final machine = context.select<DowntimeHistoryCubit, PlantMachine?>(
      (cubit) => cubit.state.machines[machineId],
    );

    return Scaffold(
      appBar: AppBar(title: Text(machine?.name ?? l10n.machineTitle)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (machine != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                '${machine.lineName} · ${machine.code}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          if (showsMttr)
            // The figure follows the period chosen for the list below.
            BlocListener<DowntimeHistoryCubit, DowntimeHistoryState>(
              listenWhen: (previous, current) =>
                  previous.filter.period != current.filter.period,
              listener: (context, state) => context
                  .read<RepairTimeCubit>()
                  .load(machineId, state.filter.period),
              child: _RepairTimeCard(machineId: machineId),
            ),
          const DowntimeHistoryFilterBar(showMachine: false),
          const Divider(height: 1),
          const Expanded(child: DowntimeHistoryList(opensMachine: false)),
        ],
      ),
    );
  }
}

/// The machine's MTTR over the chosen period and how many repairs it is
/// based on: one repair is a weaker figure than fifty.
class _RepairTimeCard extends StatelessWidget {
  const _RepairTimeCard({required this.machineId});

  final String machineId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final period = context.select<DowntimeHistoryCubit, HistoryPeriod>(
      (cubit) => cubit.state.filter.period,
    );
    final periodLabel = switch (period) {
      HistoryPeriod.lastWeek => l10n.historyLastWeek,
      HistoryPeriod.lastMonth => l10n.historyLastMonth,
    };

    return BlocBuilder<RepairTimeCubit, RepairTimeState>(
      builder: (context, state) {
        final (value, note) = switch (state) {
          RepairTimeLoading() => ('…', periodLabel),
          RepairTimeReady(:final summary) => switch (summary.meanTimeToRepair) {
            final mean? => (
              formatLasted(mean, l10n),
              '$periodLabel · ${l10n.machineMttrBasis(summary.resolvedCount)}',
            ),
            null => ('—', l10n.machineMttrNone),
          },
          RepairTimeFailed() => ('—', l10n.machineMttrFailed),
        };

        return Card(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 32,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.machineMttr, style: theme.textTheme.labelLarge),
                      Text(value, style: theme.textTheme.headlineSmall),
                      Text(
                        note,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (state is RepairTimeFailed)
                  IconButton(
                    tooltip: l10n.commonRetry,
                    icon: const Icon(Icons.refresh),
                    onPressed: () =>
                        context.read<RepairTimeCubit>().load(machineId, period),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
