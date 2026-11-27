import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/result.dart';

void main() {
  test('failures have value equality', () {
    expect(const NetworkFailure(), const NetworkFailure());
    expect(
      const ForbiddenFailure(code: 'a'),
      const ForbiddenFailure(code: 'a'),
    );
    expect(
      const ForbiddenFailure(code: 'a'),
      isNot(const ForbiddenFailure(code: 'b')),
    );
    expect(const ConflictFailure(), isNot(const NotFoundFailure()));
    expect(
      const ValidationFailure({
        'a': ['x', 'y'],
      }, code: 'c'),
      const ValidationFailure({
        'a': ['x', 'y'],
      }, code: 'c'),
    );
    expect(
      const ValidationFailure({
        'a': ['x'],
      }),
      isNot(
        const ValidationFailure({
          'a': ['y'],
        }),
      ),
    );
    expect(
      const RateLimitedFailure(retryAfter: Duration(seconds: 5)),
      const RateLimitedFailure(retryAfter: Duration(seconds: 5)),
    );
    expect(const ServerFailure('id'), const ServerFailure('id'));
    expect(const ServerFailure('id'), isNot(const ServerFailure(null)));
    expect(
      const PreconditionRequiredFailure(code: 'x').hashCode,
      const PreconditionRequiredFailure(code: 'x').hashCode,
    );
  });

  test('Result values compare', () {
    expect(const Ok<int>(1), const Ok<int>(1));
    expect(const Err<int>(NetworkFailure()), const Err<int>(NetworkFailure()));
    expect(const Ok<int>(1), isNot(const Ok<int>(2)));
    final Result<int> r = const Ok<int>(3);
    expect(switch (r) {
      Ok(:final value) => value,
      Err() => -1,
    }, 3);
  });
}
