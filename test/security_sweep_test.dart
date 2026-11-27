import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The grep checklist from FRONTEND_GUIDELINES section 22, run on `lib/` so a
/// later change cannot bring a banned pattern back. Generated files are
/// skipped.
void main() {
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where(
        (f) =>
            f.path.endsWith('.dart') &&
            !f.path.endsWith('.g.dart') &&
            !f.path.endsWith('.freezed.dart'),
      )
      .toList();

  /// Whole-line `//` and `///` comments are not scanned.
  Iterable<String> hits(
    Pattern pattern, {
    bool Function(File)? skipFile,
  }) sync* {
    for (final file in files) {
      if (skipFile != null && skipFile(file)) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].trimLeft().startsWith('//')) continue;
        if (lines[i].contains(pattern)) yield '${file.path}:${i + 1}';
      }
    }
  }

  void expectNone(String name, Pattern pattern, {bool Function(File)? skip}) {
    test('no $name in lib/', () {
      expect(hits(pattern, skipFile: skip).toList(), isEmpty);
    });
  }

  test('lib/ is found', () => expect(files.length, greaterThan(100)));

  expectNone('print(', RegExp(r'(^|[^A-Za-z_.])print\('));
  expectNone(
    'browser storage',
    RegExp(
      r'localStorage|sessionStorage|IndexedDB|indexedDB|shared_preferences|'
      r'flutter_secure_storage',
    ),
  );
  expectNone(
    'HTML injection',
    RegExp(r'innerHTML|setInnerHtml|HtmlElementView|dart:html'),
  );
  expectNone(
    'token or cookie handling',
    RegExp(r'Authorization|Bearer|cookie_jar|CookieJar|document\.cookie'),
  );
  expectNone('url_launcher', RegExp(r'launchUrl|url_launcher|window\.open'));
  expectNone(
    'network images',
    RegExp(r'Image\.network|Image\.memory|NetworkImage|MemoryImage'),
  );
  expectNone(
    'hard-coded http(s) host',
    RegExp(r'''['"]https?://'''),
    skip: (f) => f.path.endsWith('app_config.dart'),
  );

  test('debugPrint only inside a kDebugMode guard', () {
    for (final file in files) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (!lines[i].contains('debugPrint(')) continue;
        final before = lines.sublist(i < 3 ? 0 : i - 3, i).join('\n');
        expect(before, contains('kDebugMode'), reason: '${file.path}:${i + 1}');
      }
    }
  });

  test('withCredentials only in the web adapter', () {
    final found = hits('withCredentials').toList();
    expect(found.length, 1);
    expect(found.single, contains('adapter_web.dart'));
  });

  test('request DTOs carry no server-owned field', () {
    final requestFiles = files.where(
      (f) => f.path.contains('request') && f.path.contains('/data/models/'),
    );
    expect(requestFiles, isNotEmpty);
    for (final file in requestFiles) {
      final code = file
          .readAsLinesSync()
          .where((l) => !l.trimLeft().startsWith('//'))
          .join('\n');
      expect(
        code,
        isNot(contains(RegExp(r'gradedBy|enrolledBy|assignedBy|createdBy'))),
        reason: file.path,
      );
      // The enrolment status PATCH is the one allowed `status` (a client
      // choice).
      if (!file.path.endsWith('students_admin_request_dtos.dart')) {
        expect(code, isNot(contains(RegExp(r'\bstatus\b'))), reason: file.path);
      }
    }
  });
}
