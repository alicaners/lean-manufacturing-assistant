import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lean_assistant/app/app.dart';
import 'package:lean_assistant/app/di/injection.dart';
import 'package:lean_assistant/core/config/app_config.dart';
import 'package:lean_assistant/features/auth/presentation/auth_bloc.dart';
import 'package:lean_assistant/features/auth/presentation/auth_event.dart';

import 'dart:async';

import 'package:lean_assistant/core/offline/outbox_sync.dart';
import 'package:lean_assistant/features/auth/presentation/auth_state.dart';
import 'package:lean_assistant/features/andon/data/downtime_outcome_recorder.dart';
import 'package:lean_assistant/core/push/device_registration.dart';
import 'package:lean_assistant/core/push/push_messaging.dart';

/// Shared startup for every flavor.
Future<void> bootstrap(
  AppConfig config,
  FirebaseOptions firebaseOptions,
) async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: firebaseOptions);
  if (kDebugMode) {
    debugPrint('Firebase connected: ${Firebase.app().options.appId}');
  }

  configureDependencies(config);

  // Before anything is sent: the server's answers update the downtimes kept on the phone.
  getIt<DowntimeOutcomeRecorder>().start();

  // Start checking the stored session right away; the splash page waits for it.
  final authBloc = getIt<AuthBloc>()..add(const AuthCheckRequested());

  // The outbox sends for whoever is signed in; with nobody signed in, nothing is sent.
  final outboxSync = getIt<OutboxSync>();
  final devices = getIt<DeviceRegistration>();
  authBloc.stream.listen((state) {
    switch (state) {
      case AuthSignedIn(:final user):
        unawaited(outboxSync.start(user.id));
        // This phone gets the user's push notifications.
        unawaited(devices.start());
      case AuthSignedOut():
        unawaited(outboxSync.stop());
      case AuthUnknown() || AuthUnavailable():
        // Still finding out who is signed in: leave the outbox as it is.
        break;
    }
  });

  final Widget app = LeanAssistantApp(
    router: getIt<GoRouter>(),
    authBloc: authBloc,
    notices: getIt<PushMessaging>().foregroundNotices,
  );

  runApp(
    config.isProduction
        ? app
        : Directionality(
            textDirection: TextDirection.ltr,
            child: Banner(
              message: config.environment.name.toUpperCase(),
              location: BannerLocation.topEnd,
              child: app,
            ),
          ),
  );
}
