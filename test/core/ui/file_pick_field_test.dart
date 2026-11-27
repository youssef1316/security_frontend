import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/config/app_config.dart';
import 'package:frontend/core/ui/widgets/file_pick_field.dart';

String? _check(String name, {int size = 1000, bool hasBytes = true}) =>
    checkPickedFile(name: name, size: size, hasBytes: hasBytes);

void main() {
  group('checkPickedFile', () {
    test('allowed extensions pass', () {
      for (final ext in AppConfig.allowedExtensions) {
        expect(_check('file$ext'), isNull, reason: ext);
      }
    });

    test('uppercase and mixed case pass', () {
      expect(_check('REPORT.PDF'), isNull);
      expect(_check('Photo.JpG'), isNull);
    });

    test('blocked extensions fail', () {
      expect(_check('photo.jpeg'), isNotNull);
      expect(_check('setup.exe'), isNotNull);
      expect(_check('file.pdf.exe'), isNotNull);
      expect(_check('page.html'), isNotNull);
      expect(_check('archive.7z'), isNotNull);
    });

    test('the last extension decides', () {
      expect(_check('file.exe.pdf'), isNull);
      expect(_check('a.b.c.txt'), isNull);
    });

    test('no extension fails', () {
      expect(_check('README'), isNotNull);
      expect(_check('file.'), isNotNull);
      expect(_check('.pdf'), isNotNull);
      expect(_check(''), isNotNull);
    });

    test('size limit is inclusive and exact', () {
      expect(_check('a.pdf', size: AppConfig.maxUploadBytes - 1), isNull);
      expect(_check('a.pdf', size: AppConfig.maxUploadBytes), isNull);
      expect(
        _check('a.pdf', size: AppConfig.maxUploadBytes + 1),
        'The file is too large (maximum 25 MB).',
      );
    });

    test('unreadable content fails', () {
      expect(_check('a.pdf', hasBytes: false), isNotNull);
    });

    test('the type error lists the allowed extensions', () {
      expect(_check('a.exe'), contains('.pdf'));
    });
  });

  test('formatFileSize', () {
    expect(formatFileSize(0), '0 B');
    expect(formatFileSize(1023), '1023 B');
    expect(formatFileSize(1024), '1 KB');
    expect(formatFileSize(1536), '1.5 KB');
    expect(formatFileSize(26214400), '25 MB');
  });
}
