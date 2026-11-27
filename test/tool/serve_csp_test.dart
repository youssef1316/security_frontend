import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/serve_csp.dart';

void main() {
  group('safeSegments', () {
    test('refuses traversal, encoded traversal, backslash and absolute', () {
      for (final bad in [
        '/../secret',
        '/a/../../secret',
        '/%2e%2e/secret',
        '/%2E%2E/secret',
        '/a/%2e%2e/%2e%2e/secret',
        '/..%2fsecret',
        '/a%5cb',
        r'/a\b',
        r'/..\secret',
        '//etc/passwd',
        '/C:/Windows',
        '/a%00b',
        'relative/path',
        '',
        '/%zz',
      ]) {
        expect(safeSegments(bad), isNull, reason: bad);
      }
    });

    test('accepts normal paths', () {
      expect(safeSegments('/'), isEmpty);
      expect(safeSegments('/main.dart.js'), ['main.dart.js']);
      expect(safeSegments('/canvaskit/canvaskit.wasm'), [
        'canvaskit',
        'canvaskit.wasm',
      ]);
      expect(safeSegments('/courses/'), ['courses']);
    });
  });

  group('resolveFile', () {
    late Directory dir;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('serve_csp_test');
      File('${dir.path}/index.html').writeAsStringSync('<html></html>');
      File('${dir.path}/main.dart.js').writeAsStringSync('//');
    });
    tearDown(() => dir.deleteSync(recursive: true));

    test('serves files, falls back for SPA routes, 404 for missing files', () {
      final base = dir.absolute.path;
      expect(resolveFile(dir.path, '/main.dart.js'), '$base/main.dart.js');
      expect(resolveFile(dir.path, '/'), '$base/index.html');
      expect(resolveFile(dir.path, '/courses/42'), '$base/index.html');
      expect(resolveFile(dir.path, '/missing.js'), isNull);
      expect(resolveFile(dir.path, '/font-fallback-disabled/x/y.ttf'), isNull);
    });

    test('refuses traversal', () {
      expect(resolveFile(dir.path, '/../x'), isNull);
      expect(resolveFile(dir.path, '/%2e%2e/x'), isNull);
    });
  });

  test('content types and headers', () {
    expect(contentTypeFor('a.wasm'), 'application/wasm');
    expect(contentTypeFor('a.js'), startsWith('text/javascript'));
    expect(contentTypeFor('a.json'), startsWith('application/json'));
    expect(contentTypeFor('a.ttf'), 'font/ttf');
    expect(contentTypeFor('a.png'), 'image/png');
    expect(contentTypeFor('a.html'), startsWith('text/html'));
    expect(contentTypeFor('a.css'), startsWith('text/css'));
    expect(securityHeaders['X-Frame-Options'], 'DENY');
    expect(securityHeaders['Cache-Control'], 'no-store');
    expect(
      contentSecurityPolicy,
      contains("script-src 'self' 'wasm-unsafe-eval'"),
    );
    expect(
      contentSecurityPolicy,
      contains("connect-src 'self' http://localhost:5080"),
    );
  });
}
