import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/network/api_paths.dart';
import 'package:frontend/core/utils/file_download.dart';

void main() {
  group('isDownloadablePath', () {
    test('accepts relative /api/ paths', () {
      expect(isDownloadablePath('/api/me'), isTrue);
      expect(isDownloadablePath(ApiPaths.materialDownload('o1', 'm1')), isTrue);
      expect(
        isDownloadablePath(ApiPaths.materialDownload('o/1', '../m?')),
        isTrue,
      );
      expect(
        isDownloadablePath(ApiPaths.accessReportCsv(from: DateTime.utc(2026))),
        isTrue,
      );
    });

    test('refuses everything else', () {
      for (final v in [
        '',
        'api/me',
        '/other/me',
        '/api',
        'https://evil.example/api/me',
        '//evil.example/api/me',
        r'/api\..\x',
        '/api/../etc/passwd',
        '/api/%2e%2e/etc',
        '/api/%2E%2E/etc',
        '/api/./x',
        '/api/x y',
        '/api/x\n',
        'javascript:alert(1)',
        'data:text/html,hi',
      ]) {
        expect(isDownloadablePath(v), isFalse, reason: v);
      }
    });
  });

  group('downloadViaBrowser', () {
    test('a bad path throws ArgumentError before anything else', () {
      expect(
        () => downloadViaBrowser('https://evil.example/x'),
        throwsArgumentError,
      );
      expect(() => downloadViaBrowser('/not-api'), throwsArgumentError);
    });

    test('on the VM a good path is unsupported', () {
      expect(
        () => downloadViaBrowser('/api/me'),
        throwsA(isA<UnsupportedError>()),
      );
    });
  });
}
