import 'package:lean_assistant/app/di/injection.dart';
import 'package:lean_assistant/core/error/result.dart';
import 'package:lean_assistant/core/network/cursor_page.dart';
import 'package:lean_assistant/core/offline/sync_status.dart';
import 'package:lean_assistant/core/offline/sync_status_cubit.dart';
import 'package:lean_assistant/features/admin/domain/managed_user.dart';
import 'package:lean_assistant/features/admin/domain/user_admin_repository.dart';
import 'package:lean_assistant/features/admin/domain/user_filter.dart';
import 'package:lean_assistant/features/admin/presentation/user_list_cubit.dart';
import 'package:lean_assistant/features/auth/domain/auth_repository.dart';
import 'package:lean_assistant/features/auth/presentation/change_password_cubit.dart';
import 'package:lean_assistant/features/auth/presentation/login_cubit.dart';
import 'package:lean_assistant/features/dashboard/domain/health_repository.dart';
import 'package:lean_assistant/features/dashboard/domain/server_health.dart';
import 'package:lean_assistant/features/dashboard/presentation/server_status_cubit.dart';

import 'fake_auth.dart';
import 'fake_sync_status.dart';

/// Health repository that always answers "healthy", without any network.
class FakeHealthRepository implements HealthRepository {
  @override
  Future<Result<ServerHealth>> check() async => const Ok(ServerHealth.healthy);
}

/// A user list with nobody in it, without any network.
class _EmptyUserAdminRepository implements UserAdminRepository {
  @override
  Future<Result<CursorPage<ManagedUser>>> list(
    UserFilter filter, {
    String? cursor,
  }) async => const Ok(CursorPage(items: []));

  // Pages under test never change users.
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Not expected in this test.');
}

/// Pages under test only render; any real sign-in call would be a mistake.
class _UnusedAuthRepository implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Not expected in this test.');
}

/// Registers fakes for everything pages read from getIt.
/// Use in `setUp` together with `tearDown(getIt.reset)`.
void registerTestDependencies() {
  getIt
    ..registerFactory<ServerStatusCubit>(
      () => ServerStatusCubit(FakeHealthRepository()),
    )
    ..registerFactory<LoginCubit>(
      () => LoginCubit(_UnusedAuthRepository(), MockAuthBloc()),
    )
    ..registerFactory<ChangePasswordCubit>(
      () => ChangePasswordCubit(_UnusedAuthRepository(), MockAuthBloc()),
    )
    ..registerFactory<UserListCubit>(
      () => UserListCubit(_EmptyUserAdminRepository()),
    )
    ..registerFactory<SyncStatusCubit>(
      () => syncStatusCubitIn(SyncStatus.allSent),
    );
}
