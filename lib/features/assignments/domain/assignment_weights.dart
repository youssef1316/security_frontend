import 'entities/assignment.dart';

/// The graded weights of one offering must not add up to more than this (and
/// must be exactly this before a course can be completed).
const double totalWeightPercent = 100;

/// Rounds to 2 decimals, so sums of weights show no floating point noise
/// (`33.3 + 33.3 + 33.4` is exactly `100`).
double roundWeight(double value) => (value * 100).round() / 100;

/// The weight already used by the graded assignments of an offering, leaving
/// out the assignment with [excludeId] (the one being edited).
double usedWeight(Iterable<Assignment> assignments, {String? excludeId}) {
  var sum = 0.0;
  for (final a in assignments) {
    if (a.id == excludeId) continue;
    final weight = a.weightPercent;
    if (a.isGraded && weight != null) sum += weight;
  }
  return roundWeight(sum);
}

/// The weight still free for the assignment being created or edited: 100 minus
/// [usedWeight], never below 0.
double remainingWeight(Iterable<Assignment> assignments, {String? excludeId}) {
  final left = roundWeight(
    totalWeightPercent - usedWeight(assignments, excludeId: excludeId),
  );
  return left < 0 ? 0 : left;
}
