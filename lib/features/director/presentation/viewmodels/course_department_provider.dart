import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/auth/session_controller.dart';
import '../../../../core/auth/session_state.dart';

part 'course_department_provider.g.dart';

/// The department a new course will belong to: the signed-in Course
/// Director's own department (from `GET /api/me`). The server takes it from
/// the profile too, so this is only for showing it (read-only) in the form.
@immutable
class CourseDepartment {
  const CourseDepartment({required this.id, required this.name});

  final String id;

  /// Server text: only ever shown with `Text`.
  final String name;

  @override
  bool operator ==(Object other) =>
      other is CourseDepartment && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

/// The signed-in user's department, or null when the user has none (then the
/// create course form shows a message and Create is disabled; the server
/// would answer `422 course_director.no_department`).
@riverpod
CourseDepartment? courseDepartment(Ref ref) {
  final session = ref.watch(sessionControllerProvider);
  if (session is! SessionSignedIn) return null;
  final id = session.user.departmentId;
  if (id == null || id.isEmpty) return null;
  final name = session.user.departmentName;
  return CourseDepartment(
    id: id,
    name: name == null || name.isEmpty ? id : name,
  );
}
