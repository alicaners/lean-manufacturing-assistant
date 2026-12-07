import 'package:bloc_test/bloc_test.dart';
import 'package:lean_assistant/core/offline/sync_status.dart';
import 'package:lean_assistant/core/offline/sync_status_cubit.dart';

class MockSyncStatusCubit extends MockCubit<SyncStatus>
    implements SyncStatusCubit {}

/// A SyncStatusCubit that stays in [status].
MockSyncStatusCubit syncStatusCubitIn(SyncStatus status) {
  final cubit = MockSyncStatusCubit();
  whenListen(cubit, const Stream<SyncStatus>.empty(), initialState: status);
  return cubit;
}
