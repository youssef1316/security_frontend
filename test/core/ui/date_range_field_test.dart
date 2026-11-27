import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/ui/widgets/widgets.dart';

import 'support.dart';

void main() {
  testWidgets('shows the range, validates the window and clears', (
    tester,
  ) async {
    setWindow(tester, 800, 900);
    final formKey = GlobalKey<FormState>();
    DateTimeRange? reported;
    var reports = 0;
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: Form(
            key: formKey,
            child: DateRangeField(
              label: 'Report window',
              validateWindow: true,
              initialValue: DateTimeRange(
                start: DateTime(2026, 1, 1),
                end: DateTime(2026, 6, 1),
              ),
              onChanged: (r) {
                reported = r;
                reports++;
              },
            ),
          ),
        ),
      ),
    );
    expect(find.text('1 Jan 2026 – 1 Jun 2026'), findsOneWidget);
    // 151 days is more than the 90-day limit.
    expect(formKey.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.textContaining('at most 90 days'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear dates'));
    await tester.pump();
    expect(reports, 1);
    expect(reported, isNull);
    expect(find.text('1 Jan 2026 – 1 Jun 2026'), findsNothing);
    expect(formKey.currentState!.validate(), isTrue);
  });
}
