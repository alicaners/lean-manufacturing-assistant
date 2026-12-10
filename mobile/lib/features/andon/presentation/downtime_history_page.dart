import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lean_assistant/app/di/injection.dart';
import 'package:lean_assistant/app/router/app_router.dart';
import 'package:lean_assistant/core/error/failure_message.dart';
import 'package:lean_assistant/core/l10n/l10n.dart';
import 'package:lean_assistant/core/widgets/empty_view.dart';
import 'package:lean_assistant/core/widgets/error_view.dart';
import 'package:lean_assistant/core/widgets/loading_view.dart';
import 'package:lean_assistant/features/andon/domain/downtime.dart';
import 'package:lean_assistant/features/andon/domain/downtime_history_filter.dart';
import 'package:lean_assistant/features/andon/domain/downtime_status.dart';
import 'package:lean_assistant/features/andon/domain/plant_machine.dart';
import 'package:lean_assistant/features/andon/presentation/andon_labels.dart';
import 'package:lean_assistant/features/andon/presentation/downtime_history_cubit.dart';
import 'package:lean_assistant/features/andon/presentation/downtime_history_state.dart';
import 'package:lean_assistant/features/auth/presentation/auth_bloc.dart';
import 'package:lean_assistant/features/auth/presentation/auth_state.dart';

/// The plant's downtimes, the newest first and grouped by day, narrowed down
/// by period and state; scrolling down loads the older ones. A machine is
/// looked at on its own page.
class DowntimeHistoryPage extends StatelessWidget {
  const DowntimeHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final factoryId = switch (context.watch<AuthBloc>().state) {
      AuthSignedIn(:final user) => user.factoryId,
      _ => null,
    };

    if (factoryId == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.historyTitle)),
        body: EmptyView(
          message: l10n.activeNoPlant,
          icon: Icons.factory_outlined,
        ),
      );
    }

    return BlocProvider<DowntimeHistoryCubit>(
      create: (_) => getIt<DowntimeHistoryCubit>()..start(factoryId),
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.historyTitle)),
        body: const Column(
          children: [
            DowntimeHistoryFilterBar(),
            Divider(height: 1),
            Expanded(child: DowntimeHistoryList()),
          ],
        ),
      ),
    );
  }
}

/// The filters side by side; each opens its choices from the bottom.
/// A machine's own page leaves out the machine filter.
class DowntimeHistoryFilterBar extends StatelessWidget {
  const DowntimeHistoryFilterBar({super.key, this.showMachine = true});

  final bool showMachine;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<DowntimeHistoryCubit>();
    // Rebuilds only when the filter or the machines change, not on every page.
    final (filter, machines) = context
        .select<
          DowntimeHistoryCubit,
          (DowntimeHistoryFilter, Map<String, PlantMachine>)
        >((cubit) => (cubit.state.filter, cubit.state.machines));

    final periods = [
      (HistoryPeriod.lastWeek, l10n.historyLastWeek),
      (HistoryPeriod.lastMonth, l10n.historyLastMonth),
    ];
    final statuses = <(DowntimeStatus?, String)>[
      (null, l10n.historyAllStates),
      (DowntimeStatus.resolved, l10n.historyOnlyResolved),
      (DowntimeStatus.cancelled, l10n.historyOnlyCancelled),
    ];
    String labelOf<T>(List<(T, String)> options, T value) =>
        options.firstWhere((option) => option.$1 == value).$2;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      // One row of equal buttons; a long name is cut short with "…".
      child: Row(
        spacing: 8,
        children: [
          _FilterButton(
            label: labelOf(periods, filter.period),
            // The last week is where the list starts; anything else is a choice.
            active: filter.period != HistoryPeriod.lastWeek,
            onPressed: () async {
              final period = await _chooseFrom(
                context,
                title: l10n.historyPeriodTitle,
                options: periods,
                selected: filter.period,
              );
              if (period case (final chosen,)) {
                await cubit.periodChanged(chosen);
              }
            },
          ),
          _FilterButton(
            label: labelOf(statuses, filter.status),
            active: filter.status != null,
            onPressed: () async {
              final status = await _chooseFrom(
                context,
                title: l10n.historyStatusTitle,
                options: statuses,
                selected: filter.status,
              );
              if (status case (final chosen,)) {
                await cubit.statusChanged(chosen);
              }
            },
          ),
          // Only when the names arrived: a list of ids helps nobody. Picking
          // a machine opens its own page rather than narrowing this list.
          if (showMachine && machines.isNotEmpty)
            _FilterButton(
              label: l10n.historyMachineTitle,
              active: false,
              onPressed: () async {
                final machineId = await showModalBottomSheet<String>(
                  context: context,
                  isScrollControlled: true,
                  showDragHandle: true,
                  builder: (_) =>
                      _MachineSheet(machines: machines.values.toList()),
                );
                if (machineId != null && context.mounted) {
                  unawaited(context.push(AppRoutes.machineDetailOf(machineId)));
                }
              },
            ),
        ],
      ),
    );
  }
}

/// A filter's current choice with an arrow, taking an equal share of the row;
/// tinted, with a coloured outline, when it narrows the list.
class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.label,
    required this.active,
    required this.onPressed,
  });

  final String label;
  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    // The arrow after the text, as on any drop-down.
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        const Icon(Icons.arrow_drop_down, size: 20),
      ],
    );
    final colors = Theme.of(context).colorScheme;

    // One kind of button for all three, so they keep one size and shape;
    // a filter in use only changes colour.
    return Expanded(
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          // Narrow side padding: three buttons share the width of a phone.
          padding: const EdgeInsets.symmetric(horizontal: 8),
          backgroundColor: active ? colors.secondaryContainer : null,
          foregroundColor: active ? colors.onSecondaryContainer : null,
          side: active ? BorderSide(color: colors.primary) : null,
        ),
        child: child,
      ),
    );
  }
}

/// Opens [options] from the bottom with [selected] ticked. The answer is
/// wrapped in a record, so "all" (null) differs from closing the sheet.
Future<(T,)?> _chooseFrom<T>(
  BuildContext context, {
  required String title,
  required List<(T, String)> options,
  required T selected,
}) {
  return showModalBottomSheet<(T,)>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetTitle(title),
          for (final (value, label) in options)
            ListTile(
              title: Text(label),
              selected: value == selected,
              trailing: value == selected ? const Icon(Icons.check) : null,
              onTap: () => Navigator.of(sheetContext).pop((value,)),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

class _SheetTitle extends StatelessWidget {
  const _SheetTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

/// Every machine of the plant, grouped by line, with a search on top:
/// a plant may have a hundred of them.
class _MachineSheet extends StatefulWidget {
  const _MachineSheet({required this.machines});

  final List<PlantMachine> machines;

  @override
  State<_MachineSheet> createState() => _MachineSheetState();
}

class _MachineSheetState extends State<_MachineSheet> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final search = _search.trim().toLowerCase();

    // Grouped by line, then by name, as they stand on the shop floor.
    final shown =
        widget.machines
            .where(
              (machine) =>
                  search.isEmpty ||
                  machine.name.toLowerCase().contains(search) ||
                  machine.code.toLowerCase().contains(search),
            )
            .toList()
          ..sort(
            (a, b) => a.lineName == b.lineName
                ? a.name.compareTo(b.name)
                : a.lineName.compareTo(b.lineName),
          );

    // Machines sit a step in from their line's heading.
    Widget choice(PlantMachine machine) => ListTile(
      contentPadding: const EdgeInsets.only(left: 32, right: 16),
      title: Text(machine.name),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).pop(machine.id),
    );

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.9,
      builder: (context, scrollController) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetTitle(l10n.historyMachineTitle),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              onChanged: (value) => setState(() => _search = value),
              decoration: InputDecoration(
                hintText: l10n.historyMachineSearch,
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              controller: scrollController,
              children: [
                if (shown.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.historyNoMachine,
                      textAlign: TextAlign.center,
                    ),
                  ),
                for (final (index, machine) in shown.indexed) ...[
                  // A heading where a new line starts, set apart by a rule.
                  if (index == 0 ||
                      shown[index - 1].lineName != machine.lineName)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(color: theme.dividerColor),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                          child: Row(
                            children: [
                              Icon(
                                Icons.linear_scale,
                                size: 18,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                machine.lineName,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  choice(machine),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The downtimes of the [DowntimeHistoryCubit] above it, page by page,
/// with a heading where a new day starts. A row opens its machine's page,
/// except on that page itself.
class DowntimeHistoryList extends StatelessWidget {
  const DowntimeHistoryList({super.key, this.opensMachine = true});

  final bool opensMachine;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<DowntimeHistoryCubit>();

    return BlocBuilder<DowntimeHistoryCubit, DowntimeHistoryState>(
      builder: (context, state) {
        if (state.failure case final failure?) {
          return ErrorView(message: failure.message(l10n), onRetry: cubit.load);
        }

        if (state.downtimes.isEmpty) {
          return state.status == DowntimeHistoryStatus.loading
              ? const LoadingView()
              : EmptyView(
                  message: l10n.historyEmpty,
                  icon: Icons.history_outlined,
                );
        }

        final rows = _rowsOf(state.downtimes);

        return Column(
          children: [
            // A new filter is loading; the old list stays until it arrives.
            if (state.status == DowntimeHistoryStatus.loading)
              const LinearProgressIndicator(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: cubit.load,
                child: ListView.builder(
                  // Pull-to-refresh works even when the list is too short to scroll.
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: rows.length + (state.hasMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == rows.length) {
                      return _LoadMoreFooter(
                        failed: state.loadMoreFailure != null,
                      );
                    }
                    return switch (rows[index]) {
                      final DateTime day => _DayHeading(day),
                      final Downtime downtime => _HistoryTile(
                        downtime,
                        machine: state.machines[downtime.machineId],
                        onTap: opensMachine
                            ? () => context.push(
                                AppRoutes.machineDetailOf(downtime.machineId),
                              )
                            : null,
                      ),
                      _ => const SizedBox.shrink(),
                    };
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// The downtimes with the day (on the phone's clock) before each new day.
  static List<Object> _rowsOf(List<Downtime> downtimes) {
    final rows = <Object>[];
    DateTime? previous;
    for (final downtime in downtimes) {
      final opened = downtime.openedAt.toLocal();
      final day = DateTime(opened.year, opened.month, opened.day);
      if (day != previous) rows.add(day);
      previous = day;
      rows.add(downtime);
    }
    return rows;
  }
}

/// "Today", "Yesterday", or the date.
class _DayHeading extends StatelessWidget {
  const _DayHeading(this.day);

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final label = switch (today.difference(day).inDays) {
      0 => l10n.historyToday,
      1 => l10n.historyYesterday,
      _ => MaterialLocalizations.of(context).formatMediumDate(day),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        label,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// One downtime: the machine; the time, line and reason; how it ended and,
/// once resolved, how long the machine stood.
class _HistoryTile extends StatelessWidget {
  const _HistoryTile(this.downtime, {required this.machine, this.onTap});

  final Downtime downtime;
  final PlantMachine? machine;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final machine = this.machine;
    final total = downtime.totalDowntime;
    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(downtime.openedAt.toLocal()));

    // Resolved in the accent colour, cancelled in red; one still going is
    // grey here, since the active downtimes page is where it is handled.
    final (statusText, background, foreground) = switch (downtime.status) {
      DowntimeStatus.open => (
        l10n.historyWaiting,
        colors.surfaceContainerHighest,
        colors.onSurfaceVariant,
      ),
      DowntimeStatus.inProgress => (
        l10n.historyInProgress,
        colors.surfaceContainerHighest,
        colors.onSurfaceVariant,
      ),
      DowntimeStatus.resolved => (
        l10n.historyResolved,
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      DowntimeStatus.cancelled => (
        l10n.historyCancelled,
        colors.errorContainer,
        colors.onErrorContainer,
      ),
    };

    return ListTile(
      onTap: onTap,
      leading: Icon(downtime.reason.icon),
      title: Text(machine?.name ?? l10n.activeUnknownMachine),
      subtitle: Text(
        [
          time,
          if (machine != null) machine.lineName,
          downtime.reason.label(l10n),
        ].join(' · '),
      ),
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              child: Text(
                statusText,
                style: theme.textTheme.labelSmall?.copyWith(color: foreground),
              ),
            ),
          ),
          // How long the machine stood; nothing for an active or cancelled one.
          if (total != null) ...[
            const SizedBox(height: 4),
            Text(
              formatLasted(total, l10n),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// How long a finished downtime lasted, in words rather than as a counter:
/// "45 sn", "3 dk", "3 dk 21 sn", "1 sa 13 dk".
String formatLasted(Duration lasted, AppLocalizations l10n) {
  final hours = lasted.inHours;
  final minutes = lasted.inMinutes.remainder(60);
  final seconds = lasted.inSeconds.remainder(60);

  if (hours >= 1) return l10n.activeElapsedHours(hours, minutes);
  if (minutes == 0) return l10n.historySeconds(seconds);
  if (seconds == 0) return l10n.historyMinutes(minutes);
  return l10n.historyMinutesSeconds(minutes, seconds);
}

/// The last row while more downtimes exist. Being built means the user
/// scrolled near the end, so it asks for the next page.
class _LoadMoreFooter extends StatelessWidget {
  const _LoadMoreFooter({required this.failed});

  final bool failed;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DowntimeHistoryCubit>();

    if (failed) {
      return Padding(
        padding: const EdgeInsets.all(8),
        child: Center(
          child: TextButton.icon(
            onPressed: cubit.retryLoadMore,
            icon: const Icon(Icons.refresh),
            label: Text(context.l10n.commonRetry),
          ),
        ),
      );
    }

    // Not during build: changing state while the list is being drawn is not allowed.
    WidgetsBinding.instance.addPostFrameCallback((_) => cubit.loadMore());

    return const Padding(
      padding: EdgeInsets.all(16),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}
