import 'package:lean_assistant/app/bootstrap.dart';
import 'package:lean_assistant/core/config/app_config.dart';
import 'package:lean_assistant/firebase_options_dev.dart' as firebase_dev;

/// Development build: talks to the backend running on this computer.
/// By default the address is 10.0.2.2, the host computer as seen from the
/// Android emulator. A phone on a USB cable reaches it as localhost instead,
/// after `adb reverse tcp:5069 tcp:5069`:
///   flutter run --flavor dev -t lib/main_dev.dart --dart-define=API_BASE_URL=http://localhost:5069
Future<void> main() {
  return bootstrap(
    const AppConfig(
      environment: AppEnvironment.dev,
      apiBaseUrl: String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://10.0.2.2:5069',
      ),
    ),
    firebase_dev.DefaultFirebaseOptions.currentPlatform,
  );
}
