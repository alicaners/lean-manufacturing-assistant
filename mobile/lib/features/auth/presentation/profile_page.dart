import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lean_assistant/app/di/injection.dart';
import 'package:lean_assistant/app/router/app_router.dart';
import 'package:lean_assistant/core/l10n/l10n.dart';
import 'package:lean_assistant/core/offline/sync_status_cubit.dart';
import 'package:lean_assistant/core/widgets/loading_view.dart';
import 'package:lean_assistant/features/admin/presentation/user_avatar.dart';
import 'package:lean_assistant/features/auth/domain/current_user.dart';
import 'package:lean_assistant/features/auth/presentation/auth_bloc.dart';
import 'package:lean_assistant/features/auth/presentation/auth_event.dart';
import 'package:lean_assistant/features/auth/presentation/auth_state.dart';
import 'package:lean_assistant/features/auth/presentation/user_role_label.dart';

/// The signed-in user's own page: who they are, their password, signing out.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = switch (context.watch<AuthBloc>().state) {
      AuthSignedIn(:final user) => user,
      _ => null,
    };

    // Null only for a moment after signing out, before the router moves on.
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.profileTitle)),
        body: const LoadingView(),
      );
    }

    return BlocProvider<SyncStatusCubit>(
      create: (_) => getIt<SyncStatusCubit>()..watch(user.id),
      child: _ProfileView(user: user),
    );
  }
}

class _ProfileView extends StatelessWidget {
  const _ProfileView({required this.user});

  final CurrentUser user;

  Future<void> _changePassword(BuildContext context) async {
    // Read everything that needs the context before waiting.
    final messenger = ScaffoldMessenger.of(context);
    final changedMessage = context.l10n.profilePasswordChanged;

    final changed = await context.push<bool>(AppRoutes.changeOwnPassword);
    if (changed != true) return;

    messenger.showSnackBar(SnackBar(content: Text(changedMessage)));
  }

  /// Writes still waiting would not be sent until this user signs in again: ask first.
  Future<void> _signOut(BuildContext context) async {
    final authBloc = context.read<AuthBloc>();
    final waiting = context.read<SyncStatusCubit>().state.waiting;

    if (waiting > 0) {
      final l10n = context.l10n;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.profileSignOutPendingTitle),
          content: Text(l10n.profileSignOutPendingMessage(waiting)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonCancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.profileSignOutPendingConfirm),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    authBloc.add(const AuthSignOutRequested());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(child: UserAvatar(user.fullName, radius: 36)),
          const SizedBox(height: 12),
          Text(
            user.fullName,
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          Text(
            '${user.userName} · ${user.role.label(l10n)}',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.profilePasswordSection,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(l10n.profilePasswordInfo),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () => _changePassword(context),
                    icon: const Icon(Icons.key_outlined),
                    label: Text(l10n.profileChangePassword),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => _signOut(context),
            icon: const Icon(Icons.logout),
            label: Text(l10n.homeSignOut),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
            ),
          ),
        ],
      ),
    );
  }
}
