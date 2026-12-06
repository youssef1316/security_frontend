import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/features/auth/data/models/me_dto.dart';

void main() {
  Map<String, Object?> json({Object? departmentId, Object? departmentName}) => {
    'id': 'u1',
    'email': 'cd@example.com',
    'fullName': 'Dana Director',
    'roles': [
      {'role': 'CourseDirector', 'scopeType': 'global', 'scopeId': null},
    ],
    'mustChangePassword': false,
    'departmentId': departmentId,
    'departmentName': departmentName,
  };

  group('MeDto department', () {
    test('reads the department id and name', () {
      final user = MeDto.fromJson(
        json(departmentId: 'd1', departmentName: 'Computer Science'),
      ).toEntity();
      expect(user.departmentId, 'd1');
      expect(user.departmentName, 'Computer Science');
      expect(user.has(Role.courseDirector), isTrue);
    });

    test('null department fields stay null', () {
      final user = MeDto.fromJson(json()).toEntity();
      expect(user.departmentId, isNull);
      expect(user.departmentName, isNull);
    });

    test('an answer without the fields (an older server) is still read', () {
      final map = json()
        ..remove('departmentId')
        ..remove('departmentName');
      final user = MeDto.fromJson(map).toEntity();
      expect(user.departmentId, isNull);
    });

    test('the department is part of the user equality', () {
      final a = MeDto.fromJson(json(departmentId: 'd1')).toEntity();
      final b = MeDto.fromJson(json(departmentId: 'd2')).toEntity();
      expect(a == b, isFalse);
      expect(a == MeDto.fromJson(json(departmentId: 'd1')).toEntity(), isTrue);
    });
  });
}
