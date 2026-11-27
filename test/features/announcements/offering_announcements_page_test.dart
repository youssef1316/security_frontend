import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/utils/date_format.dart';
import 'package:frontend/features/announcements/domain/entities/announcement.dart';

import '../student_support.dart';

void main() {
  StudentApp app(List<Announcement> items) => StudentApp(
    offerings: FakeOfferingRepository(student: [offering('o1')]),
    offeringAnnouncements: FakeOfferingAnnouncementRepository(
      [for (final i in items) i].cast(),
    ),
  );

  testWidgets('shows title, body, author and date as plain text', (
    tester,
  ) async {
    final a = app([
      announcement(3, body: '<b>x</b>'),
      announcement(2, body: '<script>alert(1)</script>'),
    ]);
    await a.pump(tester, '/offerings/o1/announcements');
    expect(find.text('Notice 3'), findsOneWidget);
    expect(find.text('<b>x</b>'), findsOneWidget);
    expect(find.text('<script>alert(1)</script>'), findsOneWidget);
    expect(find.textContaining('Dr. Author'), findsNWidgets(2));
    expect(
      find.textContaining(formatDateTime(DateTime.utc(2026, 11, 3))),
      findsOneWidget,
    );
    // The header and the tabs are there too.
    expect(find.text('CS101 · Intro to Security'), findsOneWidget);
  });

  testWidgets('keeps the order of the server (newest first)', (tester) async {
    final a = app([announcement(3), announcement(2), announcement(1)]);
    await a.pump(tester, '/offerings/o1/announcements');
    final top = [
      for (final n in [3, 2, 1]) tester.getTopLeft(find.text('Notice $n')).dy,
    ];
    expect(top, [...top]..sort());
  });

  testWidgets('empty list has a text', (tester) async {
    await app([]).pump(tester, '/offerings/o1/announcements');
    expect(
      find.text('There are no announcements for this course yet.'),
      findsOneWidget,
    );
  });

  testWidgets('more than one page shows paging controls', (tester) async {
    final a = app([for (var i = 1; i <= 25; i++) announcement(i)]);
    await a.pump(tester, '/offerings/o1/announcements');
    expect(find.text('Page 1 of 2'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    expect(find.text('Page 2 of 2'), findsOneWidget);
    expect(find.text('Notice 25'), findsOneWidget);
  });

  for (final width in [360.0, 1280.0]) {
    testWidgets('renders without overflow at $width', (tester) async {
      final a = app([announcement(1, body: 'word ' * 300)]);
      await a.pump(tester, '/offerings/o1/announcements', width: width);
      expect(tester.takeException(), isNull);
    });
  }
}
