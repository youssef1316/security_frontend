/// The status of an enrolment, with the API spelling (lower case, as the
/// backend stores it) and the label the Students Admin sees.
enum EnrolmentStatus {
  active('active', 'Active'),
  withdrawn('withdrawn', 'Withdrawn'),
  completed('completed', 'Completed');

  const EnrolmentStatus(this.apiName, this.label);

  final String apiName;
  final String label;

  /// Null for any other text (never guessed).
  static EnrolmentStatus? fromApi(String name) =>
      EnrolmentStatus.values.where((s) => s.apiName == name).firstOrNull;

  /// The moves decision D11 allows from this status: active to withdrawn or
  /// completed, withdrawn to active, and nothing out of completed. The server
  /// checks the move again (`409 enrolment.invalid_transition`).
  List<EnrolmentStatus> get allowedTargets => switch (this) {
    EnrolmentStatus.active => const [
      EnrolmentStatus.withdrawn,
      EnrolmentStatus.completed,
    ],
    EnrolmentStatus.withdrawn => const [EnrolmentStatus.active],
    EnrolmentStatus.completed => const [],
  };
}
