import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/network/problem_details.dart';

void main() {
  test('parses a Map body', () {
    final p = ProblemDetails.tryParse({
      'status': 400,
      'title': 'One or more validation errors occurred.',
      'code': 'upload.empty',
      'correlationId': 'abc-123',
      'errors': {
        'NewPassword': ['Too short', 'Too weak'],
        'email': 'Taken',
      },
    });
    expect(p, isNotNull);
    expect(p!.status, 400);
    expect(p.code, 'upload.empty');
    expect(p.correlationId, 'abc-123');
    expect(p.errors, {
      'newPassword': ['Too short', 'Too weak'],
      'email': ['Taken'],
    });
  });

  test('parses a JSON String body', () {
    final p = ProblemDetails.tryParse(
      '{"status":409,"code":"grade.version_conflict","correlationId":"x1"}',
    );
    expect(p!.status, 409);
    expect(p.code, 'grade.version_conflict');
    expect(p.errors, isEmpty);
  });

  test('anything else gives null', () {
    expect(ProblemDetails.tryParse(null), isNull);
    expect(ProblemDetails.tryParse(''), isNull);
    expect(ProblemDetails.tryParse('   '), isNull);
    expect(ProblemDetails.tryParse('not json {'), isNull);
    expect(ProblemDetails.tryParse('42'), isNull);
    expect(ProblemDetails.tryParse('[1,2]'), isNull);
    expect(ProblemDetails.tryParse(<Object?>[1]), isNull);
    expect(ProblemDetails.tryParse(42), isNull);
    expect(ProblemDetails.tryParse(<String, Object?>{}), isNull);
    expect(ProblemDetails.tryParse({'hello': 'world'}), isNull);
  });

  test('is tolerant of wrong field types', () {
    final p = ProblemDetails.tryParse({
      'status': 'bad',
      'code': 5,
      'correlationId': ['x'],
      'errors': {
        'a': [1, 'ok', null],
        'b': 7,
        '': ['empty key'],
      },
    });
    expect(p, isNotNull);
    expect(p!.status, isNull);
    expect(p.code, isNull);
    expect(p.correlationId, isNull);
    expect(p.errors, {
      'a': ['ok'],
    });
    expect(ProblemDetails.tryParse({'errors': 'x'})!.errors, isEmpty);
  });

  test('drops a correlation id with unsafe characters', () {
    expect(
      ProblemDetails.tryParse({'correlationId': '<b>x</b>'})!.correlationId,
      isNull,
    );
    expect(
      ProblemDetails.tryParse({'correlationId': 'a' * 65})!.correlationId,
      isNull,
    );
    expect(
      ProblemDetails.tryParse({
        'correlationId': '0HN7:00000001',
      })!.correlationId,
      '0HN7:00000001',
    );
  });
}
