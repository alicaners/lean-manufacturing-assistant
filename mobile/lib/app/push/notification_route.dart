import 'package:lean_assistant/app/router/app_router.dart';
import 'package:lean_assistant/features/auth/domain/current_user.dart';

/// The page a tapped notification should open for [user], pointing out the
/// downtime it is about, or null to just open the app. [data] is what the
/// server put in the notification.
String? notificationRoute(CurrentUser user, Map<String, String> data) {
  if (data['type'] != 'downtime') return null;

  // A resolved downtime goes to the person who reported it; everything else
  // is about a machine that is still stopped.
  final route = data['status'] == 'Resolved'
      ? AppRoutes.report
      : AppRoutes.activeDowntimes;

  // Never open a page the router would turn this user away from.
  if (!canOpen(user, route)) return null;

  final downtimeId = data['downtimeId'];
  return Uri(
    path: route,
    queryParameters: downtimeId == null
        ? null
        : {AppRoutes.highlight: downtimeId},
  ).toString();
}
