import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/error/failure.dart';
import 'package:frontend/core/error/failure_messages.dart';
import 'package:frontend/core/ui/widgets/widgets.dart';

import 'support.dart';

Widget _view(AsyncValue<String> value, {VoidCallback? onRetry}) => testApp(
  Scaffold(
    body: AsyncValueView<String>(
      value: value,
      data: (s) => Text('data: $s'),
      onRetry: onRetry,
    ),
  ),
);

void main() {
  testWidgets('loading shows a labelled progress indicator', (tester) async {
    await tester.pumpWidget(_view(const AsyncLoading<String>()));
    final indicator = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    expect(indicator.semanticsLabel, 'Loading');
  });

  testWidgets('data builds the child', (tester) async {
    await tester.pumpWidget(_view(const AsyncData('hello')));
    expect(find.text('data: hello'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('a Failure shows its userMessage', (tester) async {
    const failure = NetworkFailure();
    await tester.pumpWidget(
      _view(const AsyncError<String>(failure, StackTrace.empty)),
    );
    expect(find.text(failure.userMessage), findsOneWidget);
    expect(find.byType(ErrorText), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('another error shows the generic text only', (tester) async {
    await tester.pumpWidget(
      _view(
        AsyncError<String>(
          StateError('secret internal detail 1234'),
          StackTrace.empty,
        ),
      ),
    );
    expect(find.text('Something went wrong.'), findsOneWidget);
    expect(find.textContaining('secret internal detail'), findsNothing);
    expect(find.textContaining('StateError'), findsNothing);
  });

  testWidgets('retry calls onRetry', (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      _view(
        const AsyncError<String>(NetworkFailure(), StackTrace.empty),
        onRetry: () => retries++,
      ),
    );
    await tester.tap(find.text('Try again'));
    expect(retries, 1);
  });
}
