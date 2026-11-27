import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/ui/widgets/widgets.dart';

import 'support.dart';

const _items = [
  AppNavItem(label: 'My courses', icon: Icons.school, location: '/student'),
  AppNavItem(
    label: 'Teaching offerings',
    icon: Icons.work,
    location: '/staff/offerings',
  ),
  AppNavItem(
    label: 'Announcements',
    icon: Icons.campaign,
    location: '/announcements',
  ),
  AppNavItem(label: 'Account', icon: Icons.person, location: '/account'),
];

Widget _scaffold({
  List<AppNavItem> items = _items,
  String? location = '/student/courses',
  ValueChanged<AppNavItem>? onNavigate,
}) {
  return AppScaffold(
    title: 'Home',
    destinations: items,
    currentLocation: location,
    onNavigate: onNavigate,
    drawerHeader: const Text('Header'),
    body: Column(
      children: [for (var i = 0; i < 60; i++) Text('Line $i of the content')],
    ),
  );
}

void main() {
  group('navLocationMatches', () {
    test('whole segments only', () {
      expect(navLocationMatches('/student', '/student'), isTrue);
      expect(navLocationMatches('/student', '/student/courses'), isTrue);
      expect(navLocationMatches('/student', '/student/'), isTrue);
      expect(navLocationMatches('/student', '/student?x=1'), isTrue);
      expect(navLocationMatches('/student', '/students-admin/x'), isFalse);
      expect(navLocationMatches('/student', '/students'), isFalse);
      expect(navLocationMatches('/student', null), isFalse);
      expect(navLocationMatches('/', '/'), isTrue);
      expect(navLocationMatches('/', '/student'), isFalse);
    });

    test('the longest matching item is selected', () {
      const items = [
        AppNavItem(label: 'A', icon: Icons.add, location: '/offerings'),
        AppNavItem(label: 'B', icon: Icons.add, location: '/offerings/1'),
      ];
      expect(selectedNavIndex(items, '/offerings/1/assignments'), 1);
      expect(selectedNavIndex(items, '/offerings/2'), 0);
      expect(selectedNavIndex(items, '/other'), isNull);
    });
  });

  testWidgets('compact: a drawer opened from the menu button', (tester) async {
    setWindow(tester, 360, 800);
    AppNavItem? navigated;
    await tester.pumpWidget(
      testApp(_scaffold(onNavigate: (item) => navigated = item)),
    );

    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(Drawer), findsNothing);
    expect(find.byTooltip('Open navigation menu'), findsOneWidget);

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    expect(find.byType(Drawer), findsOneWidget);
    expect(find.text('Header'), findsOneWidget);
    expect(find.text('My courses'), findsOneWidget);

    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    expect(navigated?.location, '/account');
    expect(find.byType(Drawer), findsNothing);
  });

  testWidgets('medium (800): still a drawer', (tester) async {
    setWindow(tester, 800, 1000);
    await tester.pumpWidget(testApp(_scaffold()));
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byTooltip('Open navigation menu'), findsOneWidget);
  });

  testWidgets('expanded (840): a compact rail', (tester) async {
    setWindow(tester, 840, 900);
    await tester.pumpWidget(testApp(_scaffold()));
    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.extended, isFalse);
    expect(find.byTooltip('Open navigation menu'), findsNothing);
  });

  testWidgets('large (1280): an extended rail, selection and tap', (
    tester,
  ) async {
    setWindow(tester, 1280, 900);
    AppNavItem? navigated;
    await tester.pumpWidget(
      testApp(_scaffold(onNavigate: (item) => navigated = item)),
    );
    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.extended, isTrue);
    expect(rail.selectedIndex, 0);
    expect(find.byTooltip('Open navigation menu'), findsNothing);

    await tester.tap(find.text('Announcements'));
    await tester.pump();
    expect(navigated?.location, '/announcements');
  });

  testWidgets('wide: the menu button hides and shows the rail', (
    tester,
  ) async {
    setWindow(tester, 1280, 900);
    var visible = true;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => testApp(
          AppScaffold(
            title: 'Home',
            destinations: _items,
            currentLocation: '/student',
            railVisible: visible,
            onToggleRail: () => setState(() => visible = !visible),
            body: const Text('Body'),
          ),
        ),
      ),
    );
    expect(find.byType(NavigationRail), findsOneWidget);

    await tester.tap(find.byTooltip('Hide menu'));
    await tester.pump();
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('Body'), findsOneWidget);

    await tester.tap(find.byTooltip('Show menu'));
    await tester.pump();
    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets('no toggle callback: no menu button, rail always shown', (
    tester,
  ) async {
    setWindow(tester, 1280, 900);
    await tester.pumpWidget(testApp(_scaffold()));
    expect(find.byTooltip('Hide menu'), findsNothing);
    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets('compact: no toggle button even with a callback', (
    tester,
  ) async {
    setWindow(tester, 360, 800);
    await tester.pumpWidget(
      testApp(
        AppScaffold(
          title: 'Home',
          destinations: _items,
          onToggleRail: () {},
          body: const Text('Body'),
        ),
      ),
    );
    expect(find.byTooltip('Hide menu'), findsNothing);
    expect(find.byTooltip('Open navigation menu'), findsOneWidget);
  });

  testWidgets('the selection uses whole segments', (tester) async {
    setWindow(tester, 1280, 900);
    await tester.pumpWidget(testApp(_scaffold(location: '/students-admin/x')));
    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.selectedIndex, isNull);
  });

  testWidgets('no destinations: no rail and no drawer', (tester) async {
    for (final width in [360.0, 1280.0]) {
      setWindow(tester, width, 800);
      await tester.pumpWidget(testApp(_scaffold(items: const [])));
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byTooltip('Open navigation menu'), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('the tab title comes from a Title widget', (tester) async {
    setWindow(tester, 800, 800);
    await tester.pumpWidget(testApp(_scaffold()));
    final titles = tester
        .widgetList<Title>(find.byType(Title))
        .map((t) => t.title);
    expect(titles, contains('Home · SecureLearn'));
  });

  testWidgets('long content scrolls', (tester) async {
    setWindow(tester, 800, 400);
    await tester.pumpWidget(testApp(_scaffold()));
    final scrollable = tester.state<ScrollableState>(
      find.byType(Scrollable).first,
    );
    expect(scrollable.position.maxScrollExtent, greaterThan(0));
    final before = tester.getTopLeft(find.text('Line 0 of the content')).dy;
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pump();
    final after = tester.getTopLeft(find.text('Line 0 of the content')).dy;
    expect(after, lessThan(before));
  });

  testWidgets('content is centred at most 1200 wide', (tester) async {
    setWindow(tester, 1600, 900);
    await tester.pumpWidget(
      testApp(
        const AppScaffold(
          title: 'Wide',
          body: SizedBox(key: Key('body'), height: 10),
        ),
      ),
    );
    final size = tester.getSize(find.byKey(const Key('body')));
    expect(size.width, 1200);
    final center = tester.getCenter(find.byKey(const Key('body')));
    expect(center.dx, 800);
  });

  group('no overflow at text scale 2.0', () {
    for (final size in const [
      Size(360, 800),
      Size(800, 1000),
      Size(840, 900),
      Size(1000, 900),
      Size(1280, 900),
    ]) {
      testWidgets('${size.width.toInt()}x${size.height.toInt()}', (
        tester,
      ) async {
        setWindow(tester, size.width, size.height);
        await tester.pumpWidget(testApp(_scaffold(), textScale: 2));
        expect(tester.takeException(), isNull);
        if (size.width < 840) {
          await tester.tap(find.byTooltip('Open navigation menu'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      });
    }
  });
}
