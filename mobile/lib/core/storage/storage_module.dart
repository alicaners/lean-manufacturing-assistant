import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:lean_assistant/core/offline/app_database.dart';

/// Registers storage objects from packages we cannot annotate.
@module
abstract class StorageModule {
  @lazySingleton
  FlutterSecureStorage get secureStorage => const FlutterSecureStorage();

  /// The local database file on the phone. Opened the first time it is used.
  @lazySingleton
  AppDatabase get database =>
      AppDatabase(driftDatabase(name: 'lean_assistant'));
}
