import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/result.dart';
import 'package:frontend/core/network/paged.dart';
import 'package:frontend/core/utils/date_format.dart';
import 'package:frontend/features/submissions/domain/entities/submission.dart';

import '../student_support.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Every string drawn by a `Text` or a `SelectableText` on the screen.
List<String> allTexts(WidgetTester tester) => [
  for (final w in tester.widgetList<Text>(find.byType(Text)))
    w.data ?? w.textSpan?.toPlainText() ?? '',
  for (final w in tester.widgetList<SelectableText>(
    find.byType(SelectableText),
  ))
    w.data ?? '',
];

void main() {
  group('MySubmissionsPage', () {
    testWidgets('lists the submissions with a Late chip and Download', (
      tester,
    ) async {
      final s1 = submission('s1', assignmentTitle: 'Essay', attempt: 1);
      final s2 = submission(
        's2',
        assignmentTitle: 'Lab report',
        attempt: 2,
        filename: 'lab.zip',
        isLate: true,
        size: 3 * 1024 * 1024,
      );
      final app = StudentApp(submissions: FakeSubmissionRepository([s2, s1]));
      await app.pump(tester, '/student/submissions');
      expect(find.text('Essay'), findsOneWidget);
      expect(find.text('Lab report'), findsOneWidget);
      expect(find.text('essay.pdf'), findsOneWidget);
      expect(find.text('lab.zip'), findsOneWidget);
      expect(find.text('4 KB'), findsOneWidget);
      expect(find.text('3 MB'), findsOneWidget);
      expect(find.text(formatDateTime(s1.submittedAt)), findsNWidgets(2));
      expect(find.text('0123456789ab'), findsNothing);
      expect(find.text('SHA-256'), findsNothing);
      expect(find.text('Late'), findsOneWidget);
      expect(find.text('On time'), findsOneWidget);

      await tapVisible(tester, find.text('Download').first);
      await tapVisible(tester, find.text('Download').last);
      expect(app.downloads, [
        '/api/student/submissions/s2/download',
        '/api/student/submissions/s1/download',
      ]);
    });

    testWidgets('has no grade, mark or status text at all', (tester) async {
      final app = StudentApp(
        submissions: FakeSubmissionRepository([
          submission('s1'),
          submission('s2', isLate: true),
        ]),
      );
      await app.pump(tester, '/student/submissions');
      final forbidden = RegExp(
        r'grade|mark|status|score',
        caseSensitive: false,
      );
      // The submissions page itself (not the menu): look at every text.
      final texts = allTexts(tester).where(forbidden.hasMatch).toList();
      // The menu has "My grades"; nothing else may match.
      expect(texts.where((t) => t != 'My grades'), isEmpty, reason: '$texts');
    });

    testWidgets('a file name with markup is plain text', (tester) async {
      final app = StudentApp(
        submissions: FakeSubmissionRepository([
          submission('s1', filename: '<b>x</b>.pdf'),
        ]),
      );
      await app.pump(tester, '/student/submissions');
      expect(find.text('<b>x</b>.pdf'), findsOneWidget);
    });

    testWidgets('empty list and errors', (tester) async {
      final empty = StudentApp();
      await empty.pump(tester, '/student/submissions');
      expect(find.text('You have not submitted any work yet.'), findsOneWidget);
    });

    testWidgets('paging asks for the next page', (tester) async {
      final repo = FakeSubmissionRepository([
        for (var i = 0; i < 25; i++)
          submission('s$i', filename: 'file$i.pdf', attempt: i + 1),
      ]);
      final app = StudentApp(submissions: repo);
      await app.pump(tester, '/student/submissions');
      expect(find.text('file0.pdf'), findsOneWidget);
      expect(find.text('file24.pdf'), findsNothing);
      await tapVisible(tester, find.byTooltip('Next page'));
      expect(find.text('file24.pdf'), findsOneWidget);
      expect(find.text('file0.pdf'), findsNothing);
    });

    for (final width in [360.0, 1280.0]) {
      testWidgets('renders without overflow at $width', (tester) async {
        final app = StudentApp(
          submissions: FakeSubmissionRepository([
            submission(
              's1',
              assignmentTitle: 'T' * 80,
              filename: '${'f' * 90}.pdf',
              isLate: true,
            ),
          ]),
        );
        await app.pump(tester, '/student/submissions', width: width);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('a failing list shows the message and Try again', (tester) async {
    final app = StudentApp(submissions: _FailingSubmissions());
    await app.pump(tester, '/student/submissions');
    expect(find.text('You do not have permission to do this.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}

class _FailingSubmissions extends FakeSubmissionRepository {
  @override
  Future<Result<Paged<Submission>>> listMine({
    int? page,
    int? pageSize,
  }) async => const Err(ForbiddenFailure());
}
