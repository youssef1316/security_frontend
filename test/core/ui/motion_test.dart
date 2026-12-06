import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/ui/app_theme.dart';
import 'package:frontend/core/ui/motion.dart';
import 'package:frontend/core/ui/reduced_motion_scope.dart';
import 'package:frontend/core/ui/widgets/widgets.dart';

import 'support.dart';

Widget _app(Widget child, {bool disableAnimations = false}) => MaterialApp(
  theme: buildTheme(Brightness.light),
  builder: (context, c) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: disableAnimations),
    child: c!,
  ),
  home: Scaffold(body: child),
);

double _opacityOf(WidgetTester tester, Finder inside) => tester
    .widget<Opacity>(
      find.ancestor(of: inside, matching: find.byType(Opacity)).first,
    )
    .opacity;

void main() {
  group('AppMotion', () {
    testWidgets('tokens are 120, 180 and 240 ms', (tester) async {
      late AppMotion motion;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) {
              motion = AppMotion.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(motion.quick, const Duration(milliseconds: 120));
      expect(motion.standard, const Duration(milliseconds: 180));
      expect(motion.entrance, const Duration(milliseconds: 240));
    });

    testWidgets('every token is zero when animations are disabled', (
      tester,
    ) async {
      late AppMotion motion;
      await tester.pumpWidget(
        _app(
          disableAnimations: true,
          Builder(
            builder: (context) {
              motion = AppMotion.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(motion.quick, Duration.zero);
      expect(motion.standard, Duration.zero);
      expect(motion.entrance, Duration.zero);
    });
  });

  group('FadeIn', () {
    testWidgets(
      'with disableAnimations it is fully opaque in the first frame',
      (tester) async {
        await tester.pumpWidget(
          _app(disableAnimations: true, const FadeIn(child: Text('Data'))),
        );
        expect(_opacityOf(tester, find.text('Data')), 1);
      },
    );

    testWidgets('normally it fades in over 180 ms and then settles', (
      tester,
    ) async {
      await tester.pumpWidget(_app(const FadeIn(child: Text('Data'))));
      expect(_opacityOf(tester, find.text('Data')), 0);
      await tester.pump(const Duration(milliseconds: 90));
      final mid = _opacityOf(tester, find.text('Data'));
      expect(mid, greaterThan(0));
      expect(mid, lessThan(1));
      await tester.pumpAndSettle();
      expect(_opacityOf(tester, find.text('Data')), 1);
    });

    testWidgets('a tap lands while it is still transparent', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _app(
          FadeIn(
            child: TextButton(onPressed: () => taps++, child: const Text('Go')),
          ),
        ),
      );
      await tester.tap(find.text('Go'));
      expect(taps, 1);
      await tester.pumpAndSettle();
    });
  });

  group('AsyncValueView fade is incoming only', () {
    testWidgets('the spinner is gone at once when data arrives', (
      tester,
    ) async {
      Future<void> pumpValue(AsyncValue<String> value) => tester.pumpWidget(
        _app(AsyncValueView<String>(value: value, data: (d) => Text(d))),
      );
      await pumpValue(const AsyncLoading());
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await pumpValue(const AsyncData('Ready'));
      // One frame in, mid-fade: the new data is there, the spinner is not.
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Ready'), findsOneWidget);
      await tester.pumpAndSettle();
    });
  });

  group('AuthPanel entrance', () {
    testWidgets('fades in and rises 8 px, once', (tester) async {
      setWindow(tester, 1280, 900);
      await tester.pumpWidget(_app(const AuthPanel(child: Text('Inside'))));
      final start = tester.getTopLeft(find.byType(DecoratedBox).first).dy;
      expect(_opacityOf(tester, find.text('Inside')), 0);
      await tester.pumpAndSettle();
      expect(_opacityOf(tester, find.text('Inside')), 1);
      final end = tester.getTopLeft(find.byType(DecoratedBox).first).dy;
      expect(start - end, closeTo(entranceRise, 0.01));
    });

    testWidgets('under reduced motion it is in place in the first frame', (
      tester,
    ) async {
      setWindow(tester, 1280, 900);
      await tester.pumpWidget(
        _app(disableAnimations: true, const AuthPanel(child: Text('Inside'))),
      );
      expect(_opacityOf(tester, find.text('Inside')), 1);
      final first = tester.getTopLeft(find.byType(DecoratedBox).first).dy;
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(DecoratedBox).first).dy, first);
    });
  });

  group('ReducedMotionScope', () {
    bool seen(WidgetTester tester) => MediaQuery.disableAnimationsOf(
      tester.element(find.byKey(const Key('probe'))),
    );

    Widget probe() =>
        Builder(key: const Key('probe'), builder: (_) => const SizedBox());

    testWidgets('the browser asks for reduced motion: the flag is set', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) =>
              ReducedMotionScope(read: () => true, child: child!),
          home: probe(),
        ),
      );
      expect(seen(tester), isTrue);
    });

    testWidgets('no request: the flag stays off', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) =>
              ReducedMotionScope(read: () => false, child: child!),
          home: probe(),
        ),
      );
      expect(seen(tester), isFalse);
    });

    testWidgets('it follows a change of the setting and cleans up', (
      tester,
    ) async {
      void Function(bool)? push;
      var cancelled = false;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => ReducedMotionScope(
            read: () => false,
            listen: (onChange) {
              push = onChange;
              return () => cancelled = true;
            },
            child: child!,
          ),
          home: probe(),
        ),
      );
      expect(seen(tester), isFalse);
      push!(true);
      await tester.pump();
      expect(seen(tester), isTrue);
      push!(false);
      await tester.pump();
      expect(seen(tester), isFalse);
      await tester.pumpWidget(const SizedBox());
      expect(cancelled, isTrue);
    });
  });
}
