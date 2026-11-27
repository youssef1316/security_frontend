import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/network/paged.dart';

void main() {
  String name(Map<String, dynamic> json) => json['name'] as String;

  test('fromJson with totalPages', () {
    final p = Paged.fromJson({
      'items': [
        {'name': 'a'},
        {'name': 'b'},
      ],
      'page': 2,
      'pageSize': 2,
      'totalCount': 5,
      'totalPages': 3,
    }, name);
    expect(p.items, ['a', 'b']);
    expect(p.page, 2);
    expect(p.pageSize, 2);
    expect(p.totalCount, 5);
    expect(p.totalPages, 3);
    expect(p.hasNext, isTrue);
    expect(p.hasPrevious, isTrue);
  });

  test('without totalPages it is ceil(totalCount / pageSize)', () {
    Paged<String> make(int count, int size) => Paged.fromJson({
      'items': <Object?>[],
      'page': 1,
      'pageSize': size,
      'totalCount': count,
    }, name);
    expect(make(0, 25).totalPages, 0);
    expect(make(1, 25).totalPages, 1);
    expect(make(25, 25).totalPages, 1);
    expect(make(26, 25).totalPages, 2);
    expect(make(101, 100).totalPages, 2);
    expect(make(5, 0).totalPages, 0);
  });

  test('a wrong shape throws so guard() can map it', () {
    expect(() => Paged.fromJson({'page': 1}, name), throwsA(isA<TypeError>()));
    expect(
      () => Paged.fromJson({
        'items': <Object?>[],
        'page': 'one',
        'pageSize': 1,
        'totalCount': 0,
      }, name),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => Paged.fromJson({
        'items': ['not a map'],
        'page': 1,
        'pageSize': 1,
        'totalCount': 1,
      }, name),
      throwsA(isA<TypeError>()),
    );
  });

  test('the items list cannot be changed', () {
    final p = Paged.fromJson({
      'items': <Object?>[],
      'page': 1,
      'pageSize': 1,
      'totalCount': 0,
    }, name);
    expect(() => p.items.add('x'), throwsUnsupportedError);
    expect(p.hasNext, isFalse);
    expect(p.hasPrevious, isFalse);
  });
}
