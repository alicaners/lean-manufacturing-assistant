import 'package:flutter_test/flutter_test.dart';
import 'package:lean_assistant/features/auth/domain/current_user.dart';

Map<String, Object?> _profile({String role = 'Operator'}) => {
  'id': '01a177de-2504-7c0a-a458-d380e5314fba',
  'userName': 'demo.operator',
  'fullName': 'Demo Operatör',
  'role': role,
  'mustChangePassword': false,
};

void main() {
  test('reads the profile and maps the role', () {
    final user = CurrentUser.fromJson(_profile(role: 'Supervisor'));

    expect(user.userName, 'demo.operator');
    expect(user.fullName, 'Demo Operatör');
    expect(user.role, UserRole.supervisor);
    expect(user.mustChangePassword, isFalse);
  });

  test('reads the plant and the line', () {
    final user = CurrentUser.fromJson({
      ..._profile(),
      'factoryId': 'factory-1',
      'lineId': 'line-1',
    });

    expect(user.factoryId, 'factory-1');
    expect(user.lineId, 'line-1');
  });

  test('reads a profile kept without plant and line', () {
    final user = CurrentUser.fromJson(_profile());

    expect(user.factoryId, isNull);
    expect(user.lineId, isNull);
  });

  test('rejects an unknown role', () {
    expect(
      () => CurrentUser.fromJson(_profile(role: 'Janitor')),
      throwsFormatException,
    );
  });

  test('writes each role the way the API reads it', () {
    for (final role in UserRole.values) {
      expect(UserRole.parse(role.apiName), role);
    }
  });

  test('toJson is read back by fromJson', () {
    const user = CurrentUser(
      id: 'u-1',
      userName: 'demo.technician',
      fullName: 'Demo Teknisyen',
      role: UserRole.technician,
      mustChangePassword: true,
      factoryId: 'factory-1',
      lineId: 'line-1',
    );

    final copy = CurrentUser.fromJson(user.toJson());

    expect(copy.id, user.id);
    expect(copy.userName, user.userName);
    expect(copy.fullName, user.fullName);
    expect(copy.role, user.role);
    expect(copy.mustChangePassword, user.mustChangePassword);
    expect(copy.factoryId, user.factoryId);
    expect(copy.lineId, user.lineId);
  });
}
