import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/utils/date_format.dart';

void main() {
  // These checks do not depend on the machine's time zone: the expected text is
  // built from toLocal() fields by hand.
  String pad(int n) => n.toString().padLeft(2, '0');
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  test('formatDateTime shows UTC input as local time', () {
    final utc = DateTime.utc(2026, 11, 21, 14, 5);
    final l = utc.toLocal();
    expect(
      formatDateTime(utc),
      '${l.day} ${months[l.month - 1]} ${l.year}, ${pad(l.hour)}:${pad(l.minute)}',
    );
  });

  test('formatDateTime is the same for the same instant', () {
    final utc = DateTime.utc(2026, 3, 1, 23, 30);
    final asLocal = utc.toLocal();
    expect(formatDateTime(utc), formatDateTime(asLocal));
  });

  test('formatDate drops the time', () {
    final utc = DateTime.utc(2026, 1, 5, 9, 0);
    final l = utc.toLocal();
    expect(formatDate(utc), '${l.day} ${months[l.month - 1]} ${l.year}');
  });

  test('hours use 24 hour time with two digits', () {
    final utc = DateTime.utc(2026, 6, 15, 3, 7);
    final l = utc.toLocal();
    expect(formatDateTime(utc), endsWith('${pad(l.hour)}:${pad(l.minute)}'));
  });

  group('parseApiDateTime', () {
    test('Z is UTC', () {
      final d = parseApiDateTime('2026-11-21T14:05:00Z');
      expect(d.isUtc, isTrue);
      expect(d, DateTime.utc(2026, 11, 21, 14, 5));
    });

    test('text without an offset is read as UTC', () {
      final d = parseApiDateTime('2026-11-21T14:05:00');
      expect(d.isUtc, isTrue);
      expect(d, DateTime.utc(2026, 11, 21, 14, 5));
      expect(
        parseApiDateTime('2026-11-21T14:05:00.1234567'),
        DateTime.utc(2026, 11, 21, 14, 5, 0, 123, 456),
      );
    });

    test('an offset is converted to UTC', () {
      expect(
        parseApiDateTime('2026-11-21T14:05:00+02:00'),
        DateTime.utc(2026, 11, 21, 12, 5),
      );
      expect(
        parseApiDateTime('2026-11-21T14:05:00-05:30'),
        DateTime.utc(2026, 11, 21, 19, 35),
      );
    });

    test('fractions from .NET are accepted', () {
      expect(
        parseApiDateTime('2026-11-21T14:05:00.1234567Z'),
        DateTime.utc(2026, 11, 21, 14, 5, 0, 123, 456),
      );
    });

    test('garbage throws FormatException', () {
      for (final v in ['', 'abc', '2026-11-21', '21/11/2026 10:00', 'T']) {
        expect(() => parseApiDateTime(v), throwsFormatException, reason: v);
      }
    });
  });

  group('DateOnly', () {
    test('format uses the fields as they are', () {
      expect(DateOnly.format(DateTime.utc(2026, 1, 5)), '2026-01-05');
      expect(DateOnly.format(DateTime(2026, 12, 31, 23, 59)), '2026-12-31');
      expect(DateOnly.format(DateTime.utc(999, 3, 9)), '0999-03-09');
    });

    test('parse gives a UTC midnight', () {
      final d = DateOnly.parse('2026-02-28');
      expect(d, DateTime.utc(2026, 2, 28));
      expect(d.isUtc, isTrue);
    });

    test('round trip', () {
      expect(DateOnly.format(DateOnly.parse('2028-02-29')), '2028-02-29');
    });

    test('not a real date', () {
      for (final v in [
        '2026-02-30',
        '2026-13-01',
        '2026-00-10',
        '2026-1-5',
        '26-01-05',
        '2026-01-05T00:00:00Z',
        '',
        '2027-02-29',
      ]) {
        expect(DateOnly.tryParse(v), isNull, reason: v);
        expect(() => DateOnly.parse(v), throwsFormatException, reason: v);
      }
    });

    test('fromLocal keeps the local calendar day', () {
      final local = DateTime(2026, 5, 17, 23, 59);
      expect(DateOnly.fromLocal(local), DateTime.utc(2026, 5, 17));
    });

    test('display', () {
      expect(DateOnly.display(DateTime.utc(2026, 11, 21)), '21 Nov 2026');
    });
  });
}
