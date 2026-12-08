import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lean_assistant/app/di/injection.dart';
import 'package:lean_assistant/app/router/app_router.dart';
import 'package:lean_assistant/core/error/failure.dart';
import 'package:lean_assistant/core/error/failure_message.dart';
import 'package:lean_assistant/core/l10n/l10n.dart';
import 'package:lean_assistant/core/widgets/error_view.dart';
import 'package:lean_assistant/core/widgets/loading_view.dart';
import 'package:lean_assistant/features/andon/domain/line_machine.dart';
import 'package:lean_assistant/features/andon/presentation/machine_picker_cubit.dart';
import 'package:lean_assistant/features/andon/presentation/machine_picker_state.dart';
import 'package:lean_assistant/features/auth/presentation/auth_bloc.dart';
import 'package:lean_assistant/features/auth/presentation/auth_state.dart';

/// Choosing the machine of a downtime: by its QR label, or from the user's line.
/// Closes with the chosen [LineMachine].
class MachinePickerPage extends StatelessWidget {
  const MachinePickerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final lineId = switch (context.read<AuthBloc>().state) {
      AuthSignedIn(:final user) => user.lineId,
      _ => null,
    };

    return BlocProvider<MachinePickerCubit>(
      create: (_) {
        final cubit = getIt<MachinePickerCubit>();
        if (lineId != null) unawaited(cubit.load(lineId));
        return cubit;
      },
      child: _MachinePickerView(lineId: lineId),
    );
  }
}

class _MachinePickerView extends StatelessWidget {
  const _MachinePickerView({required this.lineId});

  /// Null for a user without a line: they can only scan.
  final String? lineId;

  Future<void> _scan(BuildContext context) async {
    // Read everything that needs the context before waiting.
    final cubit = context.read<MachinePickerCubit>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;

    final scanned = await context.push<String>(AppRoutes.scanQr);
    if (scanned == null) return;

    final message = switch (await cubit.lookUp(scanned)) {
      QrFound(:final machine) => () {
        navigator.pop(machine);
        return null;
      }(),
      QrNotALabel() => l10n.machinePickerNotLabel,
      QrFailed(failure: NotFoundFailure()) => l10n.machinePickerUnknownMachine,
      QrFailed(:final failure) => failure.message(l10n),
    };

    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final line = lineId;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.machinePickerTitle)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              onPressed: () => _scan(context),
              icon: const Icon(Icons.qr_code_scanner, size: 32),
              label: Text(l10n.machinePickerScan),
              // Big enough to press with a work glove.
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(72),
              ),
            ),
          ),
          if (line == null)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                l10n.machinePickerNoLine,
                textAlign: TextAlign.center,
              ),
            )
          else
            Expanded(child: _MachineList(lineId: line)),
        ],
      ),
    );
  }
}

class _MachineList extends StatelessWidget {
  const _MachineList({required this.lineId});

  final String lineId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<MachinePickerCubit>();

    return BlocBuilder<MachinePickerCubit, MachinePickerState>(
      builder: (context, state) {
        switch (state.status) {
          case MachinePickerStatus.loading:
            return const LoadingView();
          case MachinePickerStatus.failed:
            return ErrorView(
              message: state.failure?.message(l10n),
              onRetry: () => cubit.load(lineId),
            );
          case MachinePickerStatus.ready:
            final shown = state.shown;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    onChanged: cubit.search,
                    decoration: InputDecoration(
                      labelText: l10n.machinePickerSearch,
                      prefixIcon: const Icon(Icons.search),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: shown.isEmpty
                      ? Center(child: Text(l10n.machinePickerNoMatch))
                      : ListView.builder(
                          itemCount: shown.length,
                          itemBuilder: (context, index) =>
                              _MachineTile(shown[index]),
                        ),
                ),
              ],
            );
        }
      },
    );
  }
}

class _MachineTile extends StatelessWidget {
  const _MachineTile(this.machine);

  final LineMachine machine;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.precision_manufacturing_outlined),
      title: Text(machine.name),
      subtitle: Text(machine.code),
      minVerticalPadding: 16,
      onTap: () => Navigator.of(context).pop(machine),
    );
  }
}
