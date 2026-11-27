import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/session_controller.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/utils/date_format.dart';
import 'package:frontend/features/announcements/announcements_providers.dart';
import 'package:frontend/features/announcements/domain/entities/announcement.dart';
import 'package:frontend/features/announcements/presentation/pages/global_announcements_page.dart';
import 'package:frontend/features/announcements/presentation/widgets/latest_announcements_panel.dart';
import 'package:go_router/go_router.dart';

import '../../core/ui/support.dart';
import '../../support/fakes.dart';
import '../../support/harness.dart';

Announcement _a(int n, {String? body}) => Announcement(
  id: 'a$n',
  title: 'Title $n',
  body: body ?? 'Body $n',
  authorName: 'Dr. Author',
  publishedAt: DateTime.utc(2026, 11, n),
);

void main() {
  Future<void> pumpPage(
    WidgetTester tester,
    Widget page,
    FakeAnnouncementRepository repo,
  ) async {
    setWindow(tester, 1200, 900);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => page),
        GoRoute(
          path: '/announcements',
          builder: (_, _) => const Text('all announcements'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionControllerProvider.overrideWith(
            () => FakeSessionController(SessionSignedIn(makeUser())),
          ),
          announcementRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('/announcements renders title and body as plain text', (
    tester,
  ) async {
    final repo = FakeAnnouncementRepository([
      _a(1, body: '<b>x</b>'),
      _a(2, body: '<script>alert(1)</script>'),
    ]);
    await pumpPage(tester, const GlobalAnnouncementsPage(), repo);
    // Markup is literal text, never interpreted.
    expect(find.text('<b>x</b>'), findsOneWidget);
    expect(find.text('<script>alert(1)</script>'), findsOneWidget);
    expect(find.text('Title 1'), findsOneWidget);
    expect(find.textContaining('Dr. Author'), findsNWidgets(2));
    expect(
      find.textContaining(formatDateTime(DateTime.utc(2026, 11, 1))),
      findsOneWidget,
    );
    // Read only: no create or delete controls.
    expect(find.byIcon(Icons.delete), findsNothing);
    expect(find.text('Delete'), findsNothing);
    expect(find.text('Create'), findsNothing);
  });

  testWidgets('an empty list shows a text', (tester) async {
    await pumpPage(
      tester,
      const GlobalAnnouncementsPage(),
      FakeAnnouncementRepository([]),
    );
    expect(find.text('There are no announcements yet.'), findsOneWidget);
  });

  testWidgets('the latest panel is compact and links to the full list', (
    tester,
  ) async {
    final repo = FakeAnnouncementRepository([
      _a(3, body: '<i>hi</i>'),
      _a(2),
      _a(1),
    ]);
    await pumpPage(
      tester,
      const Scaffold(body: LatestAnnouncementsPanel()),
      repo,
    );
    expect(find.text('Latest announcements'), findsOneWidget);
    expect(find.text('<i>hi</i>'), findsOneWidget);
    expect(find.text('Title 3'), findsOneWidget);
    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
    expect(find.text('all announcements'), findsOneWidget);
  });
}
