/// The answer of "publish all drafts": how many grades were released (0 when
/// nothing was left) and which submissions they belong to.
final class BulkPublishResult {
  const BulkPublishResult({
    required this.assignmentId,
    required this.publishedCount,
    required this.submissionIds,
  });

  final String assignmentId;
  final int publishedCount;
  final List<String> submissionIds;
}
