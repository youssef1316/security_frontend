import '../../../core/error/result.dart';
import '../../../core/network/paged.dart';

/// The page size of a bounded search (the largest the server accepts).
const int boundedPageSize = 100;

/// A bounded search reads at most this many pages (1000 items). A longer list
/// is treated as "not found" instead of loading it all.
const int boundedMaxPages = 10;

typedef PageFetcher<T> =
    Future<Result<Paged<T>>> Function(int page, int pageSize);

/// Reads pages from [fetch] (page 1, 2, ... at most [maxPages]) and returns
/// the items that pass [where] (all items when it is null). With [firstOnly]
/// the scan stops at the first match. The first failure ends the scan.
Future<Result<List<T>>> scanPages<T>(
  PageFetcher<T> fetch, {
  bool Function(T item)? where,
  bool firstOnly = false,
  int maxPages = boundedMaxPages,
}) async {
  final found = <T>[];
  for (var page = 1; page <= maxPages; page++) {
    final result = await fetch(page, boundedPageSize);
    switch (result) {
      case Err(:final failure):
        return Err<List<T>>(failure);
      case Ok(:final value):
        for (final item in value.items) {
          if (where == null || where(item)) {
            found.add(item);
            if (firstOnly) return Ok<List<T>>(found);
          }
        }
        if (page >= value.totalPages) return Ok<List<T>>(found);
    }
  }
  return Ok<List<T>>(found);
}
