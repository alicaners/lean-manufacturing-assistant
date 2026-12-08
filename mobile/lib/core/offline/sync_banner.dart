import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lean_assistant/app/di/injection.dart';
import 'package:lean_assistant/core/l10n/l10n.dart';
import 'package:lean_assistant/core/offline/sync_status.dart';
import 'package:lean_assistant/core/offline/sync_status_cubit.dart';

/// Tells the user when the phone is offline or writes are still waiting to be sent.
/// Hidden when everything has reached the server.
class SyncBanner extends StatelessWidget {
  const SyncBanner({super.key, required this.userId, this.offlineMessage});

  final String userId;

  /// What being offline means on this page, when nothing waits to be sent.
  /// By default: what you do is kept and sent later. A page whose actions
  /// need the network says so instead.
  final String? offlineMessage;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SyncStatusCubit>(
      create: (_) => getIt<SyncStatusCubit>()..watch(userId),
      child: BlocBuilder<SyncStatusCubit, SyncStatus>(
        builder: (context, status) {
          if (!status.isVisible) {
            return const SizedBox.shrink();
          }

          final l10n = context.l10n;
          final colors = Theme.of(context).colorScheme;
          final (icon, message) = switch (status) {
            SyncStatus(online: false, waiting: 0) => (
              Icons.cloud_off_outlined,
              offlineMessage ?? l10n.syncOffline,
            ),
            SyncStatus(online: false, :final waiting) => (
              Icons.cloud_off_outlined,
              l10n.syncOfflineWaiting(waiting),
            ),
            SyncStatus(:final waiting) => (
              Icons.cloud_upload_outlined,
              l10n.syncSending(waiting),
            ),
          };

          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Material(
              color: colors.secondaryContainer,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(icon, color: colors.onSecondaryContainer),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        message,
                        style: TextStyle(color: colors.onSecondaryContainer),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
