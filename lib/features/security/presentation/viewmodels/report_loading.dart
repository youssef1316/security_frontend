import '../../../../core/error/result.dart';
import '../../../../core/network/paged.dart';

/// The page of a result, or its failure thrown (an `AsyncValue` keeps it).
Paged<T> unwrapPage<T>(Result<Paged<T>> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final failure) => throw failure,
};
