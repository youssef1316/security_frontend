/// A programme of a department: id, code, name.
final class Programme {
  const Programme({required this.id, required this.code, required this.name});

  final String id;
  final String code;
  final String name;
}

/// A department with its programmes (`GET /api/departments`, unpaged). Names
/// are server text: only ever shown with `Text`.
final class Department {
  const Department({
    required this.id,
    required this.code,
    required this.name,
    this.programmes = const [],
  });

  final String id;
  final String code;
  final String name;
  final List<Programme> programmes;
}
