import '../../../core/network/paged.dart';

/// Maps the items of a page and keeps the paging fields. The other features
/// use it too, so no repository repeats the copy.
Paged<R> mapPaged<T, R>(Paged<T> page, R Function(T item) convert) => Paged<R>(
  items: List<R>.unmodifiable(page.items.map(convert)),
  page: page.page,
  pageSize: page.pageSize,
  totalCount: page.totalCount,
  totalPages: page.totalPages,
);

/// Reads a JSON object body, or throws a `FormatException` (which `guard()`
/// turns into a `ServerFailure`).
Map<String, dynamic> asJsonObject(Object? data) {
  if (data is! Map<String, dynamic>) {
    throw const FormatException('Unexpected response');
  }
  return data;
}
