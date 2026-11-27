import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/ui/breakpoints.dart';

void main() {
  test('WindowSize.fromWidth boundaries', () {
    expect(WindowSize.fromWidth(0), WindowSize.compact);
    expect(WindowSize.fromWidth(599), WindowSize.compact);
    expect(WindowSize.fromWidth(599.9), WindowSize.compact);
    expect(WindowSize.fromWidth(600), WindowSize.medium);
    expect(WindowSize.fromWidth(839), WindowSize.medium);
    expect(WindowSize.fromWidth(840), WindowSize.expanded);
    expect(WindowSize.fromWidth(1199), WindowSize.expanded);
    expect(WindowSize.fromWidth(1200), WindowSize.large);
    expect(WindowSize.fromWidth(4000), WindowSize.large);
  });

  test('layout constants', () {
    expect(contentMaxWidth, 1200);
    expect(formMaxWidth, 560);
  });
}
