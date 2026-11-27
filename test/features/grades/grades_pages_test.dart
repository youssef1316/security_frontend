import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/utils/date_format.dart';

import '../student_support.dart';

void main() {
  testWidgets('shows assignment, attempt, "mark / max", feedback, release', (
    tester,
  ) async {
    final g = grade('s1', title: 'Essay', attempt: 2, mark: 85.5);
    final app = StudentApp(
      grades: FakeGradeRepository([g, grade('s2', title: 'Lab', mark: 70)]),
    );
    await app.pump(tester, '/student/grades');
    expect(find.text('Essay'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('85.5 / 100'), findsOneWidget);
    expect(find.text('70 / 100'), findsOneWidget);
    expect(find.text('Well done.'), findsNWidgets(2));
    expect(find.text(formatDateTime(g.releasedAt)), findsNWidgets(2));
  });

  testWidgets('feedback with markup is plain text and long feedback wraps', (
    tester,
  ) async {
    final long = 'This is a long piece of feedback. ' * 40;
    final app = StudentApp(
      grades: FakeGradeRepository([
        grade('s1', feedback: '<b>x</b>'),
        grade('s2', title: 'Lab', feedback: long),
        grade('s3', title: 'Quiz', feedback: null),
      ]),
    );
    await app.pump(tester, '/student/grades');
    expect(find.text('<b>x</b>'), findsOneWidget);
    expect(find.text(long), findsOneWidget);
    expect(find.text('No feedback'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an empty list says there are no published grades', (
    tester,
  ) async {
    final app = StudentApp();
    await app.pump(tester, '/student/grades');
    expect(find.text('No published grades yet.'), findsOneWidget);
  });

  for (final width in [360.0, 1280.0]) {
    testWidgets('renders without overflow at $width', (tester) async {
      final app = StudentApp(
        grades: FakeGradeRepository([
          grade(
            's1',
            title: 'T' * 90,
            feedback: 'long feedback ' * 60,
            mark: 999.99,
            maxMark: 999.99,
          ),
        ]),
      );
      await app.pump(tester, '/student/grades', width: width);
      expect(tester.takeException(), isNull);
    });
  }
}
