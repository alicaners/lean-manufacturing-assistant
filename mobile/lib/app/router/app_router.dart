import 'package:go_router/go_router.dart';
import 'package:lean_assistant/app/router/forbidden_page.dart';
import 'package:lean_assistant/app/router/not_found_page.dart';
import 'package:lean_assistant/app/router/stream_listenable.dart';
import 'package:lean_assistant/features/admin/domain/managed_user.dart';
import 'package:lean_assistant/features/admin/presentation/create_user_page.dart';
import 'package:lean_assistant/features/admin/presentation/edit_access_page.dart';
import 'package:lean_assistant/features/admin/presentation/machine_page.dart';
import 'package:lean_assistant/features/admin/presentation/organization_page.dart';
import 'package:lean_assistant/features/admin/presentation/user_detail_page.dart';
import 'package:lean_assistant/features/admin/presentation/users_page.dart';
import 'package:lean_assistant/features/andon/presentation/active_downtimes_page.dart';
import 'package:lean_assistant/features/andon/presentation/downtime_history_page.dart';
import 'package:lean_assistant/features/andon/presentation/machine_detail_page.dart';
import 'package:lean_assistant/features/andon/presentation/machine_picker_page.dart';
import 'package:lean_assistant/features/andon/presentation/report_downtime_page.dart';
import 'package:lean_assistant/features/andon/presentation/qr_scanner_page.dart';
import 'package:lean_assistant/features/auth/domain/current_user.dart';
import 'package:lean_assistant/features/auth/domain/permission.dart';
import 'package:lean_assistant/features/auth/presentation/auth_bloc.dart';
import 'package:lean_assistant/features/auth/presentation/auth_state.dart';
import 'package:lean_assistant/features/auth/presentation/change_password_page.dart';
import 'package:lean_assistant/features/auth/presentation/login_page.dart';
import 'package:lean_assistant/features/auth/presentation/profile_page.dart';
import 'package:lean_assistant/features/auth/presentation/splash_page.dart';
import 'package:lean_assistant/features/dashboard/presentation/home_page.dart';

/// All route paths in one place, so they are never typed as raw strings.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String home = '/';
  static const String login = '/login';
  static const String changePassword = '/change-password';
  static const String forbidden = '/forbidden';
  static const String organization = '/organization';
  static const String machine = '/organization/machines/:id';
  static const String profile = '/profile';
  static const String changeOwnPassword = '/profile/password';
  static const String users = '/users';
  static const String newUser = '/users/new';
  static const String userDetail = '/users/:id';
  static const String editAccess = '/users/:id/access';
  static const String report = '/report';
  static const String reportMachine = '/report/machine';
  static const String scanQr = '/report/machine/scan';
  static const String activeDowntimes = '/active-downtimes';
  static const String history = '/history';
  static const String machines = '/machines';
  static const String machineDetail = '/machines/:id';

  /// Query parameter naming the downtime a page should point out,
  /// e.g. `/active-downtimes?highlight=<id>` after a notification is tapped.
  static const String highlight = 'highlight';

  /// The address of one machine's page.
  static String machineOf(String id) => '/organization/machines/$id';

  /// The address of one machine's downtimes and MTTR.
  static String machineDetailOf(String id) => '/machines/$id';

  /// The address of one user's detail page.
  static String userDetailOf(String id) => '/users/$id';

  /// The address of the page that changes one user's access.
  static String editAccessOf(String id) => '/users/$id/access';
}

/// Builds the app's router. Every navigation, and every change of the
/// sign-in state, passes through [authRedirect].
GoRouter createRouter(AuthBloc authBloc) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: StreamListenable(authBloc.stream),
    redirect: (context, state) => authRedirect(authBloc.state, state.uri.path),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.changePassword,
        builder: (context, state) => const ChangePasswordPage(),
      ),
      GoRoute(
        path: AppRoutes.forbidden,
        builder: (context, state) => const ForbiddenPage(),
      ),
      GoRoute(
        path: AppRoutes.organization,
        builder: (context, state) => const OrganizationPage(),
      ),
      GoRoute(
        path: AppRoutes.machine,
        builder: (context, state) =>
            MachinePage(machineId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfilePage(),
      ),
      GoRoute(
        path: AppRoutes.changeOwnPassword,
        builder: (context, state) =>
            const ChangePasswordPage(isRequired: false),
      ),
      GoRoute(
        path: AppRoutes.users,
        builder: (context, state) => const UsersPage(),
      ),
      // Before the detail route, so "new" is not read as a user id.
      GoRoute(
        path: AppRoutes.newUser,
        builder: (context, state) => const CreateUserPage(),
      ),
      GoRoute(
        path: AppRoutes.userDetail,
        builder: (context, state) =>
            UserDetailPage(userId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.editAccess,
        // Opened from the detail page, which hands over the user it shows.
        builder: (context, state) => switch (state.extra) {
          final ManagedUser user => EditAccessPage(user: user),
          _ => const NotFoundPage(),
        },
      ),
      GoRoute(
        path: AppRoutes.report,
        builder: (context, state) => ReportDowntimePage(
          highlightId: state.uri.queryParameters[AppRoutes.highlight],
        ),
      ),
      GoRoute(
        path: AppRoutes.reportMachine,
        builder: (context, state) => const MachinePickerPage(),
      ),
      GoRoute(
        path: AppRoutes.scanQr,
        builder: (context, state) => const QrScannerPage(),
      ),
      GoRoute(
        path: AppRoutes.activeDowntimes,
        builder: (context, state) => ActiveDowntimesPage(
          highlightId: state.uri.queryParameters[AppRoutes.highlight],
        ),
      ),
      GoRoute(
        path: AppRoutes.history,
        builder: (context, state) => const DowntimeHistoryPage(),
      ),
      GoRoute(
        path: AppRoutes.machineDetail,
        builder: (context, state) =>
            MachineDetailPage(machineId: state.pathParameters['id']!),
      ),
    ],
    errorBuilder: (context, state) => const NotFoundPage(),
  );
}

/// Pages a signed-in user has no reason to see.
const Set<String> _entryPages = {
  AppRoutes.splash,
  AppRoutes.login,
  AppRoutes.changePassword,
};

/// Pages (and the pages under them) that only some roles may open: a role
/// needs one of the listed permissions. The server checks every request
/// as well; this only keeps users away from screens that would fail for them.
const Map<String, Set<Permission>> _requiredPermissions = {
  AppRoutes.users: {Permission.manageUsers},
  AppRoutes.organization: {Permission.manageOrganization},
  AppRoutes.report: {Permission.reportDowntime},
  // Technicians work on them; supervisors and managers follow them.
  AppRoutes.activeDowntimes: {
    Permission.resolveDowntime,
    Permission.viewDashboard,
  },
  // The same people look back at how the downtimes went.
  AppRoutes.history: {Permission.resolveDowntime, Permission.viewDashboard},
  // A machine's page is the history of that one machine.
  AppRoutes.machines: {Permission.resolveDowntime, Permission.viewDashboard},
};

/// Where the user should be instead of [location], or null to stay there.
///
/// While the session is being checked (or cannot be checked), only the
/// splash page is shown; signed-out users only see the sign-in page;
/// a user with a temporary password only sees the change-password page;
/// everyone else never sees those entry pages again, and is sent to the
/// forbidden page instead of a page their role may not open.
String? authRedirect(AuthState auth, String location) {
  return switch (auth) {
    AuthUnknown() ||
    AuthUnavailable() => location == AppRoutes.splash ? null : AppRoutes.splash,
    AuthSignedOut() => location == AppRoutes.login ? null : AppRoutes.login,
    AuthSignedIn(:final user) when user.mustChangePassword =>
      location == AppRoutes.changePassword ? null : AppRoutes.changePassword,
    AuthSignedIn(:final user) => _signedInRedirect(user, location),
  };
}

String? _signedInRedirect(CurrentUser user, String location) {
  if (_entryPages.contains(location)) return AppRoutes.home;

  final required = _requiredPermissionsOf(location);
  if (required != null && !required.any(user.role.can)) {
    return AppRoutes.forbidden;
  }

  return null;
}

/// The permissions [location] needs one of, also for pages under it
/// (e.g. `/users/42` needs the same permission as `/users`).
Set<Permission>? _requiredPermissionsOf(String location) {
  for (final MapEntry(:key, :value) in _requiredPermissions.entries) {
    if (location == key || location.startsWith('$key/')) return value;
  }
  return null;
}

/// Whether [user] may open [location]: the router would not send them elsewhere.
bool canOpen(CurrentUser user, String location) =>
    authRedirect(AuthSignedIn(user), location) == null;
