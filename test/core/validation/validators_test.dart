import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/validation/validators.dart';

void main() {
  group('required and notBlankTrimmed', () {
    test('null, empty and blank fail', () {
      for (final v in [null, '', '   ', '\t\n']) {
        expect(Validators.required(v), 'This field is required');
        expect(Validators.notBlankTrimmed(v), isNotNull);
      }
      expect(Validators.required(null, 'Title'), 'Title is required');
      expect(Validators.notBlankTrimmed('', 'Title'), 'Title cannot be blank');
    });

    test('text passes', () {
      expect(Validators.required('a'), isNull);
      expect(Validators.required(' a '), isNull);
      expect(Validators.notBlankTrimmed(' a '), isNull);
    });
  });

  group('email', () {
    test('valid', () {
      expect(Validators.email('a@b.co'), isNull);
      expect(Validators.email('first.last+tag@uni.edu.eg'), isNull);
    });

    test('invalid', () {
      for (final v in ['a', 'a@b', '@b.co', 'a@.', 'a b@c.de', 'a@b c.de']) {
        expect(Validators.email(v), 'Enter a valid email', reason: v);
      }
      expect(Validators.email(''), 'Email is required');
      expect(Validators.email(null), 'Email is required');
    });

    test('length boundary 256', () {
      final ok = '${'a' * (256 - '@b.co'.length)}@b.co';
      expect(ok.length, 256);
      expect(Validators.email(ok), isNull);
      expect(Validators.email('a$ok'), 'Email is too long');
    });
  });

  group('newPassword', () {
    test('11 characters fail, 12 pass', () {
      expect(Validators.newPassword('Abcdefgh1!x'), 'At least 12 characters');
      expect(Validators.newPassword('Abcdefgh1!xy'), isNull);
    });

    test('each class is required', () {
      expect(Validators.newPassword(null), 'At least 12 characters');
      expect(Validators.newPassword('abcdefgh1!xy'), 'Add an uppercase letter');
      expect(Validators.newPassword('ABCDEFGH1!XY'), 'Add a lowercase letter');
      expect(Validators.newPassword('Abcdefghij!xy'), 'Add a digit');
      expect(Validators.newPassword('Abcdefghij1xy'), 'Add a symbol');
    });
  });

  group('mark', () {
    String? m(String? v, [double max = 100]) => Validators.mark(v, max: max);

    test('boundaries', () {
      expect(m('0'), isNull);
      expect(m('100'), isNull);
      expect(m('100.00'), isNull);
      expect(m('100.01'), 'Must be between 0 and 100');
      expect(m('-0.01'), 'Must be between 0 and 100');
      expect(m('99.99'), isNull);
    });

    test('decimals', () {
      expect(m('12.5'), isNull);
      expect(m('12.34'), isNull);
      expect(m('12.345'), 'At most 2 decimal places');
      expect(m('12.340'), 'At most 2 decimal places');
    });

    test('not a number', () {
      for (final v in [
        null,
        '',
        ' ',
        'abc',
        '1e2',
        'NaN',
        'Infinity',
        '1,5',
        '.5',
        '5.',
      ]) {
        expect(m(v), 'Enter a number', reason: '$v');
      }
    });

    test('a fractional maximum is shown as it is', () {
      expect(m('11', 10.5), 'Must be between 0 and 10.5');
      expect(m('10.5', 10.5), isNull);
    });

    test('surrounding spaces are ignored', () {
      expect(m(' 50 '), isNull);
    });
  });

  group('maxMark', () {
    test('boundaries', () {
      expect(Validators.maxMark('0'), 'Must be above 0 and at most 999.99');
      expect(Validators.maxMark('0.00'), 'Must be above 0 and at most 999.99');
      expect(Validators.maxMark('0.01'), isNull);
      expect(Validators.maxMark('999.99'), isNull);
      expect(Validators.maxMark('1000'), 'Must be above 0 and at most 999.99');
      expect(
        Validators.maxMark('999.991'),
        'Must be above 0 and at most 999.99',
      );
      expect(Validators.maxMark('100'), isNull);
    });

    test('decimals and junk', () {
      expect(Validators.maxMark('10.123'), 'At most 2 decimal places');
      expect(Validators.maxMark('abc'), 'Enter a number');
      expect(Validators.maxMark(null), 'Enter a number');
      expect(Validators.maxMark('-5'), 'Must be above 0 and at most 999.99');
    });
  });

  group('courseCode', () {
    test('valid', () {
      expect(Validators.courseCode('CS'), isNull);
      expect(Validators.courseCode('CS101'), isNull);
      expect(Validators.courseCode('A' * 20), isNull);
    });

    test('invalid', () {
      for (final v in [
        null,
        '',
        'C',
        'A' * 21,
        'cs101',
        'CS 101',
        'CS-101',
        'CS101\n',
      ]) {
        expect(
          Validators.courseCode(v),
          '2-20 uppercase letters or digits',
          reason: '$v',
        );
      }
    });
  });

  group('credits', () {
    test('boundaries', () {
      expect(Validators.credits('1'), isNull);
      expect(Validators.credits('120'), isNull);
      expect(Validators.credits('0'), 'Between 1 and 120');
      expect(Validators.credits('121'), 'Between 1 and 120');
    });

    test('junk', () {
      for (final v in [null, '', 'x', '1.5', '-3', '+3', '1e1']) {
        expect(Validators.credits(v), 'Between 1 and 120', reason: '$v');
      }
    });
  });

  group('academicYear', () {
    test('valid', () {
      expect(Validators.academicYear('2025/26'), isNull);
      expect(Validators.academicYear('2099/00'), isNull);
      expect(Validators.academicYear('1999/00'), isNull);
    });

    test('second part must follow the first', () {
      expect(Validators.academicYear('2025/27'), isNotNull);
      expect(Validators.academicYear('2025/25'), isNotNull);
      expect(Validators.academicYear('2025/24'), isNotNull);
      expect(Validators.academicYear('2099/99'), isNotNull);
    });

    test('bad format', () {
      for (final v in [
        null,
        '',
        '2025',
        '2025/2026',
        '25/26',
        '2025-26',
        '2025/6',
        ' 2025/26',
      ]) {
        expect(
          Validators.academicYear(v),
          'Format YYYY/YY, for example 2025/26',
          reason: '$v',
        );
      }
    });
  });

  group('maxLen', () {
    test('boundary', () {
      expect(Validators.maxLen(null, 5), isNull);
      expect(Validators.maxLen('abcde', 5), isNull);
      expect(Validators.maxLen('abcdef', 5), 'Max 5 characters');
    });
  });

  group('dateWindow', () {
    final from = DateTime.utc(2026, 1, 1);

    test('both empty is fine (server default)', () {
      expect(Validators.dateWindow(null, null), isNull);
    });

    test('only one date is an error', () {
      expect(Validators.dateWindow(from, null), isNotNull);
      expect(Validators.dateWindow(null, from), isNotNull);
    });

    test('from must be before to', () {
      expect(
        Validators.dateWindow(from, from),
        'The start must be before the end',
      );
      expect(
        Validators.dateWindow(from, from.subtract(const Duration(days: 1))),
        'The start must be before the end',
      );
      expect(
        Validators.dateWindow(from, from.add(const Duration(seconds: 1))),
        isNull,
      );
    });

    test('90 days is the limit', () {
      expect(
        Validators.dateWindow(from, from.add(const Duration(days: 90))),
        isNull,
      );
      expect(
        Validators.dateWindow(
          from,
          from.add(const Duration(days: 90, seconds: 1)),
        ),
        'The range can be at most 90 days',
      );
      expect(
        Validators.dateWindow(from, from.add(const Duration(days: 91))),
        isNotNull,
      );
    });
  });
}
