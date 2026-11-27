/// The two roles a Course Director may hand out.
enum StaffRole {
  ta('TA', 'Teaching assistant'),
  lecturer('Lecturer', 'Lecturer');

  const StaffRole(this.apiName, this.label);

  final String apiName;
  final String label;

  /// Null for any other name (never guessed).
  static StaffRole? fromApi(String name) =>
      StaffRole.values.where((r) => r.apiName == name).firstOrNull;
}

/// A TA or Lecturer on one offering. No email. Names are server text.
final class StaffMember {
  const StaffMember({
    required this.userId,
    required this.fullName,
    required this.role,
    required this.validFrom,
    this.universityId,
    this.validUntil,
  });

  final String userId;
  final String fullName;
  final String? universityId;
  final StaffRole role;
  final DateTime validFrom;
  final DateTime? validUntil;
}

/// A person found by the staff directory: id, name, university id only.
final class StaffDirectoryEntry {
  const StaffDirectoryEntry({
    required this.id,
    required this.fullName,
    this.universityId,
  });

  final String id;
  final String fullName;
  final String? universityId;
}

/// What the Course Director sets when assigning staff. The assigner is the
/// signed-in user, so there is no `assignedBy`.
final class StaffAssignmentInput {
  const StaffAssignmentInput({
    required this.userId,
    required this.role,
    this.validUntil,
  });

  final String userId;
  final StaffRole role;

  /// A future time, or null (no end).
  final DateTime? validUntil;
}
