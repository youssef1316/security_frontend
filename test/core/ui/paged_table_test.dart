import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/network/paged.dart';
import 'package:frontend/core/ui/widgets/widgets.dart';

import 'support.dart';

Paged<String> _page({
  List<String> items = const ['alpha', 'beta'],
  int page = 2,
  int totalPages = 3,
  int totalCount = 12,
}) => Paged<String>(
  items: items,
  page: page,
  pageSize: 5,
  totalCount: totalCount,
  totalPages: totalPages,
);

Widget _table(
  Paged<String> page, {
  ValueChanged<int>? onPageChanged,
  ValueChanged<String>? onRowTap,
  bool actions = false,
  String? emptyText,
}) {
  return testApp(
    Scaffold(
      body: SingleChildScrollView(
        child: PagedTable<String>(
          columns: [
            PagedColumn<String>('Name', (s) => Text(s)),
            PagedColumn<String>(
              'Length',
              (s) => Text('${s.length}'),
              numeric: true,
            ),
          ],
          page: page,
          onPageChanged: onPageChanged ?? (_) {},
          onRowTap: onRowTap,
          emptyText: emptyText ?? 'Nothing to show yet.',
          rowActions: actions
              ? (s) => [TextButton(onPressed: () {}, child: Text('Open $s'))]
              : null,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('800 wide: a DataTable with header labels', (tester) async {
    setWindow(tester, 800, 800);
    await tester.pumpWidget(_table(_page(), actions: true));
    expect(find.byType(DataTable), findsOneWidget);
    expect(find.byType(Card), findsNothing);
    expect(find.text('Name'), findsOneWidget);
    expect(find.text('Length'), findsOneWidget);
    expect(find.text('Actions'), findsOneWidget);
    expect(find.text('alpha'), findsOneWidget);
    expect(find.text('Open beta'), findsOneWidget);
  });

  testWidgets('600 wide is still a table, 599 is cards', (tester) async {
    setWindow(tester, 600, 800);
    await tester.pumpWidget(_table(_page()));
    expect(find.byType(DataTable), findsOneWidget);
    setWindow(tester, 599, 800);
    await tester.pumpWidget(_table(_page()));
    await tester.pump();
    expect(find.byType(DataTable), findsNothing);
  });

  testWidgets('360 wide: cards from the same columns, actions at the bottom', (
    tester,
  ) async {
    setWindow(tester, 360, 800);
    await tester.pumpWidget(_table(_page(), actions: true));
    expect(find.byType(DataTable), findsNothing);
    expect(find.byType(Card), findsNWidgets(2));
    expect(find.text('Name:'), findsNWidgets(2));
    expect(find.text('Length:'), findsNWidgets(2));
    expect(find.text('alpha'), findsOneWidget);
    expect(find.text('Open alpha'), findsOneWidget);
    // The actions come after the last field in the card.
    expect(
      tester.getTopLeft(find.text('Open alpha')).dy,
      greaterThan(tester.getTopLeft(find.text('Length:').first).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('row tap works in table and cards', (tester) async {
    final tapped = <String>[];
    setWindow(tester, 800, 800);
    await tester.pumpWidget(_table(_page(), onRowTap: tapped.add));
    await tester.tap(find.text('alpha'));
    await tester.pump();
    setWindow(tester, 360, 800);
    await tester.pumpWidget(_table(_page(), onRowTap: tapped.add));
    await tester.pump();
    await tester.tap(find.text('beta'));
    await tester.pump();
    expect(tapped, ['alpha', 'beta']);
  });

  testWidgets('paging: label, tooltips and callbacks', (tester) async {
    setWindow(tester, 800, 800);
    final pages = <int>[];
    await tester.pumpWidget(_table(_page(), onPageChanged: pages.add));
    expect(find.text('Page 2 of 3 · 12 items'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous page'));
    await tester.tap(find.byTooltip('Next page'));
    expect(pages, [1, 3]);
  });

  testWidgets('paging buttons are disabled at the ends', (tester) async {
    setWindow(tester, 800, 800);
    final pages = <int>[];
    await tester.pumpWidget(_table(_page(page: 1), onPageChanged: pages.add));
    IconButton button(String tooltip) => tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip(tooltip),
        matching: find.byType(IconButton),
      ),
    );
    expect(button('Previous page').onPressed, isNull);
    expect(button('Next page').onPressed, isNotNull);

    await tester.pumpWidget(_table(_page(page: 3), onPageChanged: pages.add));
    expect(button('Previous page').onPressed, isNotNull);
    expect(button('Next page').onPressed, isNull);
    await tester.tap(find.byTooltip('Next page'), warnIfMissed: false);
    expect(pages, isEmpty);
  });

  testWidgets('empty: the empty text and no table', (tester) async {
    setWindow(tester, 800, 800);
    await tester.pumpWidget(
      _table(
        _page(items: const [], page: 1, totalPages: 0, totalCount: 0),
        emptyText: 'No users yet.',
      ),
    );
    expect(find.text('No users yet.'), findsOneWidget);
    expect(find.byType(DataTable), findsNothing);
    expect(find.byTooltip('Next page'), findsNothing);
  });

  testWidgets('default empty text', (tester) async {
    setWindow(tester, 360, 800);
    await tester.pumpWidget(
      _table(_page(items: const [], page: 1, totalPages: 0, totalCount: 0)),
    );
    expect(find.text('Nothing to show yet.'), findsOneWidget);
  });

  testWidgets('no overflow at text scale 2.0', (tester) async {
    for (final width in [360.0, 800.0]) {
      setWindow(tester, width, 900);
      await tester.pumpWidget(
        testApp(
          Scaffold(
            body: SingleChildScrollView(
              child: PagedTable<String>(
                columns: [PagedColumn<String>('Name', (s) => Text(s))],
                page: _page(),
                onPageChanged: (_) {},
                rowActions: (s) => [
                  TextButton(onPressed: () {}, child: Text('Open $s')),
                ],
              ),
            ),
          ),
          textScale: 2,
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'width $width');
    }
  });
}
