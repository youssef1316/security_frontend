/// A person found by the student lookup: id, name, university id only.
final class StudentLookupEntry {
  const StudentLookupEntry({
    required this.id,
    required this.fullName,
    this.universityId,
  });

  final String id;
  final String fullName;
  final String? universityId;
}
