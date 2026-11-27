/// One page of a list, as every paged route returns it (FD8).
final class Paged<T> {
  const Paged({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.totalCount,
    required this.totalPages,
  });

  final List<T> items;
  final int page;
  final int pageSize;
  final int totalCount;
  final int totalPages;

  /// Reads `{items, page, pageSize, totalCount, totalPages}`. `totalPages` may
  /// be missing (the access report has none): it is then
  /// `ceil(totalCount / pageSize)`. A wrong shape throws a `TypeError` or
  /// `FormatException`, which `guard()` turns into a `ServerFailure`.
  factory Paged.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic> item) item,
  ) {
    final rawItems = json['items'] as List<dynamic>;
    final pageSize = _int(json['pageSize']);
    final totalCount = _int(json['totalCount']);
    final totalPages = json['totalPages'] == null
        ? (pageSize <= 0 ? 0 : (totalCount + pageSize - 1) ~/ pageSize)
        : _int(json['totalPages']);
    return Paged<T>(
      items: List<T>.unmodifiable(
        rawItems.map((e) => item((e as Map<dynamic, dynamic>).cast())),
      ),
      page: _int(json['page']),
      pageSize: pageSize,
      totalCount: totalCount,
      totalPages: totalPages,
    );
  }

  bool get hasNext => page < totalPages;
  bool get hasPrevious => page > 1;

  static int _int(Object? value) {
    if (value is int) return value;
    if (value is num && value == value.truncate()) return value.toInt();
    throw FormatException('Expected an integer, got $value');
  }
}
