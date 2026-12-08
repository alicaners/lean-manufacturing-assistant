/// What the app may show and do depends on this. Mirrors the backend's `Role`.
enum UserRole {
  operator,
  supervisor,
  technician,
  manager,
  admin;

  /// The API writes roles as text, e.g. "Supervisor".
  static UserRole parse(Object? value) => switch (value) {
    'Operator' => UserRole.operator,
    'Supervisor' => UserRole.supervisor,
    'Technician' => UserRole.technician,
    'Manager' => UserRole.manager,
    'Admin' => UserRole.admin,
    _ => throw FormatException('Unknown role: $value'),
  };

  /// How the API writes the role; the opposite of [parse].
  String get apiName => switch (this) {
    UserRole.operator => 'Operator',
    UserRole.supervisor => 'Supervisor',
    UserRole.technician => 'Technician',
    UserRole.manager => 'Manager',
    UserRole.admin => 'Admin',
  };
}

/// The signed-in user, as `GET /api/auth/me` returns it.
class CurrentUser {
  const CurrentUser({
    required this.id,
    required this.userName,
    required this.fullName,
    required this.role,
    required this.mustChangePassword,
    this.factoryId,
    this.lineId,
  });

  /// Throws [FormatException] if a field is missing, has the wrong type,
  /// or the role is unknown. The plant and the line may be missing: a profile
  /// kept by an older app version has neither.
  factory CurrentUser.fromJson(Object? json) {
    if (json case final Map<String, Object?> map) {
      if (map case {
        'id': final String id,
        'userName': final String userName,
        'fullName': final String fullName,
        'role': final String role,
        'mustChangePassword': final bool mustChangePassword,
      }) {
        return CurrentUser(
          id: id,
          userName: userName,
          fullName: fullName,
          role: UserRole.parse(role),
          mustChangePassword: mustChangePassword,
          factoryId: _optionalText(map['factoryId']),
          lineId: _optionalText(map['lineId']),
        );
      }
    }

    throw const FormatException('Unexpected user response.');
  }

  final String id;
  final String userName;
  final String fullName;
  final UserRole role;
  final bool mustChangePassword;

  /// Empty only for a system admin.
  final String? factoryId;

  /// Set for operators and supervisors assigned to one line.
  final String? lineId;

  /// The same shape as the API's response, so [CurrentUser.fromJson] reads both.
  Map<String, Object?> toJson() => {
    'id': id,
    'userName': userName,
    'fullName': fullName,
    'role': role.apiName,
    'mustChangePassword': mustChangePassword,
    'factoryId': factoryId,
    'lineId': lineId,
  };

  static String? _optionalText(Object? value) => value is String ? value : null;
}
