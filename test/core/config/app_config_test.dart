import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/config/app_config.dart';

void main() {
  group('configError', () {
    test('release with a URL is refused', () {
      expect(
        configError(isRelease: true, apiBaseUrl: 'http://localhost:5080'),
        isNotNull,
      );
      expect(
        configError(isRelease: true, apiBaseUrl: 'https://api.example.com'),
        isNotNull,
      );
    });

    test('release with an empty URL is fine', () {
      expect(configError(isRelease: true, apiBaseUrl: ''), isNull);
    });

    test('debug with an empty URL is fine', () {
      expect(configError(isRelease: false, apiBaseUrl: ''), isNull);
    });

    test('debug with a host and optional port is fine', () {
      for (final url in [
        'http://localhost:5080',
        'http://127.0.0.1:5080',
        'https://api.example.com',
        'http://[::1]:5080',
      ]) {
        expect(
          configError(isRelease: false, apiBaseUrl: url),
          isNull,
          reason: url,
        );
      }
    });

    test('a path, query, fragment or credentials are refused', () {
      for (final url in [
        'http://localhost:5080/api',
        'http://localhost:5080/',
        'http://localhost:5080?x=1',
        'http://localhost:5080#x',
        'http://user:pass@localhost:5080',
        'http://user@localhost:5080',
      ]) {
        expect(
          configError(isRelease: false, apiBaseUrl: url),
          isNotNull,
          reason: url,
        );
      }
    });

    test('other schemes, missing hosts and junk are refused', () {
      for (final url in [
        'ftp://localhost',
        'javascript:alert(1)',
        'localhost:5080',
        '//localhost:5080',
        'http://',
        'not a url',
        'http://local host',
        ' http://localhost:5080',
      ]) {
        expect(
          configError(isRelease: false, apiBaseUrl: url),
          isNotNull,
          reason: url,
        );
      }
    });
  });

  test('constants', () {
    expect(AppConfig.apiBaseUrl, isEmpty);
    expect(AppConfig.maxUploadBytes, 25 * 1024 * 1024);
    expect(AppConfig.allowedExtensions, {
      '.pdf',
      '.docx',
      '.pptx',
      '.xlsx',
      '.zip',
      '.txt',
      '.png',
      '.jpg',
    });
    expect(AppConfig.idleWarning, const Duration(minutes: 25));
    expect(AppConfig.idleTimeout, const Duration(minutes: 30));
    expect(AppConfig.reportMaxWindow, const Duration(days: 90));
  });
}
