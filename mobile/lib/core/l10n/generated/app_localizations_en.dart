// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Lean Manufacturing Assistant';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonLoading => 'Loading…';

  @override
  String get errorGenericTitle => 'Something went wrong';

  @override
  String get errorGenericMessage =>
      'The operation could not be completed. Please try again later.';

  @override
  String get emptyGenericMessage => 'Nothing here yet.';

  @override
  String get homeEmptyMessage => 'Screens will appear here soon.';

  @override
  String get loginTitle => 'Sign in';

  @override
  String get notFoundTitle => 'Page not found';

  @override
  String get notFoundMessage => 'The page you are looking for does not exist.';

  @override
  String get commonGoHome => 'Go to home';

  @override
  String get errorNetwork =>
      'Cannot reach the server. Check your internet connection.';

  @override
  String get errorUnauthorized =>
      'Your session has expired. Please sign in again.';

  @override
  String get errorForbidden => 'You do not have permission to do this.';

  @override
  String get errorNotFound => 'The record could not be found.';

  @override
  String get errorConflict =>
      'Someone else changed this record. Please check its latest state.';

  @override
  String get errorValidation => 'Please check the highlighted fields.';

  @override
  String get serverStatusTitle => 'Server connection';

  @override
  String get serverStatusChecking => 'Checking…';

  @override
  String get serverStatusOnline => 'Connected';

  @override
  String get serverStatusDegraded =>
      'Connected, some services are running slowly';

  @override
  String get serverStatusRefresh => 'Check again';

  @override
  String get splashChecking => 'Checking your session…';

  @override
  String homeWelcome(String name) {
    return 'Welcome, $name';
  }

  @override
  String get homeSignOut => 'Sign out';

  @override
  String get loginSubtitle => 'Sign in with your account to continue.';

  @override
  String get loginUserName => 'User name';

  @override
  String get loginPassword => 'Password';

  @override
  String get loginSubmit => 'Sign in';

  @override
  String get loginInvalidCredentials =>
      'The user name or password is incorrect.';

  @override
  String get fieldRequired => 'This field is required.';

  @override
  String get errorRateLimited =>
      'Too many attempts. Please try again in a minute.';

  @override
  String get changePasswordTitle => 'Change your password';

  @override
  String get changePasswordRequiredInfo =>
      'An administrator set your password. Choose your own password to continue.';

  @override
  String get changePasswordCurrent => 'Current password';

  @override
  String get changePasswordNew => 'New password';

  @override
  String get changePasswordConfirm => 'New password (again)';

  @override
  String get changePasswordSubmit => 'Change password';

  @override
  String changePasswordTooShort(int min) {
    return 'The password must be at least $min characters.';
  }

  @override
  String get changePasswordSameAsCurrent =>
      'The new password must differ from the current one.';

  @override
  String get changePasswordMismatch => 'The passwords do not match.';

  @override
  String get changePasswordWrongCurrent => 'The current password is incorrect.';

  @override
  String get forbiddenTitle => 'You cannot open this page';

  @override
  String get forbiddenMessage =>
      'This page is not available for your role. Contact your administrator if you need it.';

  @override
  String homeRole(String role) {
    return 'Your role: $role';
  }

  @override
  String get homeManageUsers => 'Manage users';

  @override
  String get roleOperator => 'Operator';

  @override
  String get roleSupervisor => 'Supervisor';

  @override
  String get roleTechnician => 'Maintenance technician';

  @override
  String get roleManager => 'Manager';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get usersTitle => 'Users';

  @override
  String get usersSearchHint => 'Search by name or user name';

  @override
  String get usersAll => 'All';

  @override
  String get usersActive => 'Active';

  @override
  String get usersInactive => 'Inactive';

  @override
  String get usersAllRoles => 'All roles';

  @override
  String get usersEmpty => 'No users match these filters.';

  @override
  String get usersTemporaryPassword =>
      'Temporary password: changed at first sign-in';

  @override
  String get usersNew => 'New user';

  @override
  String get usersCreated => 'User created.';

  @override
  String get userFormFullName => 'Full name';

  @override
  String get userFormTemporaryPassword => 'Temporary password';

  @override
  String get userFormPasswordInfo =>
      'The user replaces this password with their own at first sign-in. Share it with them in a safe way.';

  @override
  String get userFormRole => 'Role';

  @override
  String get userFormPlant => 'Plant';

  @override
  String get userFormAllPlants => 'All plants (system admin)';

  @override
  String get userFormLine => 'Line';

  @override
  String get userFormLinesFailed => 'The lines could not be loaded.';

  @override
  String get userFormUserNameInvalid =>
      'Only letters, digits, dots, underscores and hyphens are allowed.';

  @override
  String get userFormUserNameTaken => 'This user name is already in use.';

  @override
  String get userFormOutsideScope =>
      'You can only manage users of your own plant.';

  @override
  String get userFormSubmit => 'Create user';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get userDetailTitle => 'User';

  @override
  String get userDetailTemporaryPassword => 'Temporary password';

  @override
  String get userDetailSelfInfo =>
      'This is your own account. You cannot deactivate it or reset its password here.';

  @override
  String get userDetailAccountSection => 'Account status';

  @override
  String get userDetailActiveInfo =>
      'The account is active. Deactivating it blocks sign-in and closes open sessions.';

  @override
  String get userDetailInactiveInfo =>
      'The account is inactive. The user cannot sign in.';

  @override
  String get userDetailDeactivate => 'Deactivate';

  @override
  String get userDetailActivate => 'Activate';

  @override
  String get userDetailDeactivateTitle => 'Deactivate this user?';

  @override
  String userDetailDeactivateMessage(String name) {
    return '$name will no longer be able to sign in, and their sessions on every device will be closed.';
  }

  @override
  String get userDetailPasswordSection => 'Password';

  @override
  String get userDetailPasswordInfo =>
      'If the user forgot their password, give them a new temporary one. Their sessions on every device are closed and they must change it at first sign-in.';

  @override
  String get userDetailResetPassword => 'Give temporary password';

  @override
  String get userDetailResetPasswordTitle => 'New temporary password';

  @override
  String get userDetailResetPasswordSubmit => 'Set password';

  @override
  String get userDetailActivated => 'User activated.';

  @override
  String get userDetailDeactivated => 'User deactivated.';

  @override
  String get userDetailPasswordReset =>
      'Temporary password set. Share it with the user in a safe way.';

  @override
  String get userFormPlantsFailed => 'The plants could not be loaded.';

  @override
  String get userDetailAccessSection => 'Access';

  @override
  String userDetailAccessInfo(String role) {
    return 'Role: $role. Changing the role, plant or line closes the user\'s sessions.';
  }

  @override
  String get userDetailEditAccess => 'Change access';

  @override
  String get userDetailAccessChanged => 'Access updated.';

  @override
  String get editAccessInfo =>
      'Saving closes the user\'s sessions on every device; they must sign in again with their new access.';

  @override
  String get editAccessSave => 'Save';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profilePasswordSection => 'Password';

  @override
  String get profilePasswordInfo =>
      'Changing your password closes your sessions on other devices; you stay signed in on this one.';

  @override
  String get profileChangePassword => 'Change my password';

  @override
  String get profilePasswordChanged => 'Your password was changed.';

  @override
  String get homeManageOrganization => 'Manage organization';

  @override
  String get organizationTitle => 'Organization';

  @override
  String get organizationAddDepartment => 'Add department';

  @override
  String get organizationAddLine => 'Add line';

  @override
  String get organizationAddMachine => 'Add machine';

  @override
  String get organizationRename => 'Rename';

  @override
  String get organizationName => 'Name';

  @override
  String get organizationMachineCode => 'Machine code';

  @override
  String get organizationCodeInvalid =>
      'Only letters, digits and hyphens are allowed.';

  @override
  String organizationLineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines',
      one: '1 line',
    );
    return '$_temp0';
  }

  @override
  String organizationMachineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count machines',
      one: '1 machine',
    );
    return '$_temp0';
  }

  @override
  String get organizationNoPlants => 'There are no plants yet.';

  @override
  String get organizationNoDepartments => 'This plant has no departments yet.';

  @override
  String get organizationNoLines => 'No lines yet.';

  @override
  String get organizationNoMachines => 'No machines yet.';

  @override
  String get organizationSaved => 'Saved.';

  @override
  String get organizationConflict =>
      'This name or code is already in use here.';

  @override
  String get machineTitle => 'Machine';

  @override
  String get machineLabelInfo =>
      'This QR code goes on the machine. Operators scan it to choose the machine when they report a stop.';

  @override
  String get machineShareLabel => 'Share label';

  @override
  String get machineShareFailed => 'The label could not be shared.';

  @override
  String get machineRegenerate => 'New QR code';

  @override
  String get machineRegenerateTitle => 'Make a new QR code?';

  @override
  String get machineRegenerateMessage =>
      'The old label stops working at once. Print the new label and put it on the machine in place of the old one.';

  @override
  String get machineRegenerated =>
      'New QR code made. Remember to replace the label.';

  @override
  String get syncOffline =>
      'Offline. What you do is kept on this device and sent when the connection is back.';

  @override
  String syncOfflineWaiting(int count) {
    return 'Offline. $count change(s) waiting to be sent; they will go automatically when the connection is back.';
  }

  @override
  String syncSending(int count) {
    return 'Sending $count change(s)…';
  }

  @override
  String get profileSignOutPendingTitle => 'Changes not sent yet';

  @override
  String profileSignOutPendingMessage(int count) {
    return '$count of your changes have not reached the server yet. If you sign out, they will not be sent until you sign in with this account again.';
  }

  @override
  String get profileSignOutPendingConfirm => 'Sign out anyway';

  @override
  String get machinePickerTitle => 'Choose a machine';

  @override
  String get machinePickerScan => 'Scan the QR label';

  @override
  String get machinePickerSearch => 'Machine name or code';

  @override
  String get machinePickerNoLine =>
      'No line is assigned to you. Scan the machine\'s QR label.';

  @override
  String get machinePickerNoMatch => 'No machine matches the search.';

  @override
  String get machinePickerNotLabel => 'This is not a machine label.';

  @override
  String get machinePickerUnknownMachine => 'No machine has this label.';

  @override
  String get qrScannerTitle => 'Scan QR';

  @override
  String get qrScannerHint => 'Point the camera at the machine\'s QR label.';

  @override
  String get homeReportDowntime => 'Report a downtime';

  @override
  String get reportTitle => 'Report a downtime';

  @override
  String get reportChooseMachine => 'Choose the machine';

  @override
  String get reportChangeMachine => 'Change';

  @override
  String get reportReasonLabel => 'Reason';

  @override
  String get reasonMechanical => 'Mechanical';

  @override
  String get reasonElectrical => 'Electrical';

  @override
  String get reasonMaterial => 'Material';

  @override
  String get reasonQuality => 'Quality';

  @override
  String get reportDescription => 'Note (optional)';

  @override
  String get reportSubmit => 'Report the downtime';

  @override
  String get reportSaved => 'Report queued. Its result will appear below.';

  @override
  String get reportRecent => 'My recent reports';

  @override
  String get reportNoRecent => 'You have not reported a downtime yet.';

  @override
  String get syncStatePending => 'Waiting to be sent';

  @override
  String get syncStateAccepted => 'Sent to maintenance';

  @override
  String get syncStateRejected => 'Not sent';

  @override
  String get rejectionAlreadyActive =>
      'This machine already has an open downtime.';

  @override
  String get rejectionNotAllowed =>
      'You may not report a downtime for this machine.';

  @override
  String get rejectionMachineNotFound => 'This machine no longer exists.';

  @override
  String get rejectionInvalid => 'The report was not accepted.';

  @override
  String get homeActiveDowntimes => 'Active downtimes';

  @override
  String get activeTitle => 'Active downtimes';

  @override
  String get activeEmpty => 'No active downtimes right now.';

  @override
  String get activeNoPlant => 'You are not assigned to a plant.';

  @override
  String get activeWaiting => 'Waiting for a technician';

  @override
  String get activeTakenByYou => 'You took it';

  @override
  String get activeTakenByOther => 'Taken by another technician';

  @override
  String get activeUnknownMachine => 'Unknown machine';

  @override
  String activeElapsedHours(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get activeTake => 'Take it';

  @override
  String get activeResolve => 'Resolved';

  @override
  String get activeTaken => 'The downtime is yours.';

  @override
  String get activeTakenByOtherNow =>
      'Another technician has just taken this downtime.';

  @override
  String get activeNoLongerOpen => 'This downtime is no longer open.';

  @override
  String get activeResolved => 'Downtime closed. The machine runs again.';

  @override
  String get activeResolveTitle => 'Close the downtime';

  @override
  String get activeResolveNote => 'What was done? (optional)';

  @override
  String get activeResolveConfirm => 'Close';

  @override
  String get activeOffline =>
      'Offline. The list may be out of date; taking and closing need a connection.';

  @override
  String get syncOfflineNothingKept =>
      'Offline. Until the connection is back, what you see may be out of date.';

  @override
  String get reportCancel => 'Cancel';

  @override
  String get reportCancelTitle => 'Cancel the report';

  @override
  String get reportCancelMessage =>
      'Was this reported by mistake? If cancelled, it leaves the maintenance team\'s list.';

  @override
  String get reportCancelConfirm => 'Cancel it';

  @override
  String get reportCancelReason => 'Reported by mistake';

  @override
  String get reportCancelled => 'Cancelled';

  @override
  String get reportCancelDone => 'Report cancelled.';

  @override
  String get reportCancelTooLate =>
      'This downtime can no longer be cancelled; a technician may have taken it.';

  @override
  String get pushOpen => 'Open';

  @override
  String get reportInProgress => 'A technician is working on it';

  @override
  String get reportResolved => 'Resolved, the machine is running';

  @override
  String get homeDowntimeHistory => 'Downtime history';

  @override
  String get historyTitle => 'Downtime history';

  @override
  String get historyLastWeek => 'Last 7 days';

  @override
  String get historyLastMonth => 'Last 30 days';

  @override
  String get historyAllStates => 'All states';

  @override
  String get historyResolved => 'Resolved';

  @override
  String get historyCancelled => 'Cancelled';

  @override
  String get historyInProgress => 'Being repaired';

  @override
  String get historyEmpty => 'No downtimes match these filters.';

  @override
  String get historyWaiting => 'Waiting';

  @override
  String get historyOnlyResolved => 'Resolved ones';

  @override
  String get historyOnlyCancelled => 'Cancelled ones';

  @override
  String get historyPeriodTitle => 'Period';

  @override
  String get historyStatusTitle => 'State';

  @override
  String get historyMachineTitle => 'Choose a machine';

  @override
  String get historyMachineSearch => 'Search machines';

  @override
  String get historyNoMachine => 'No machine by that name.';

  @override
  String get historyToday => 'Today';

  @override
  String get historyYesterday => 'Yesterday';

  @override
  String historySeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String historyMinutesSeconds(int minutes, int seconds) {
    return '$minutes min $seconds s';
  }

  @override
  String historyMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get machineMttr => 'Mean time to repair (MTTR)';

  @override
  String machineMttrBasis(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count resolved downtimes',
      one: '1 resolved downtime',
    );
    return '$_temp0';
  }

  @override
  String get machineMttrNone => 'Nothing was resolved in this period.';

  @override
  String get machineMttrFailed => 'Couldn\'t load the repair time.';
}
