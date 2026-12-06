import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/validation/validators.dart';
import 'package:frontend/features/assignments/assignments_strings.dart';
import 'package:frontend/features/assignments/domain/assignment_weights.dart';

import '../student_support.dart';

void main() {
  group('usedWeight and remainingWeight', () {
    test('only graded assignments count', () {
      final list = [
        assignment('a1', isGraded: true, weight: 30),
        assignment('a2'),
        assignment('a3', isGraded: true, weight: 25.5),
      ];
      expect(usedWeight(list), 55.5);
      expect(remainingWeight(list), 44.5);
    });

    test('the assignment being edited is left out', () {
      final list = [
        assignment('a1', isGraded: true, weight: 30),
        assignment('a2', isGraded: true, weight: 50),
      ];
      expect(usedWeight(list, excludeId: 'a2'), 30);
      expect(remainingWeight(list, excludeId: 'a2'), 70);
    });

    test('an empty offering has the whole 100% free', () {
      expect(usedWeight(const []), 0);
      expect(remainingWeight(const []), 100);
    });

    test('a graded row with no weight counts as 0', () {
      expect(usedWeight([assignment('a1', isGraded: true)]), 0);
    });

    test('a weight on an ungraded row is ignored', () {
      expect(usedWeight([assignment('a1', weight: 40)]), 0);
    });

    test('no floating point noise: 33.3 + 33.3 + 33.4 is exactly 100', () {
      final list = [
        assignment('a1', isGraded: true, weight: 33.3),
        assignment('a2', isGraded: true, weight: 33.3),
        assignment('a3', isGraded: true, weight: 33.4),
      ];
      expect(usedWeight(list), 100);
      expect(remainingWeight(list), 0);
    });

    test('the remaining weight is never below 0', () {
      final list = [
        assignment('a1', isGraded: true, weight: 80),
        assignment('a2', isGraded: true, weight: 40),
      ];
      expect(remainingWeight(list), 0);
    });
  });

  group('Validators.weightPercent', () {
    test('a number above 0 and at most 100', () {
      expect(Validators.weightPercent('25'), isNull);
      expect(Validators.weightPercent('100'), isNull);
      expect(Validators.weightPercent('0.5'), isNull);
      expect(Validators.weightPercent('0'), isNotNull);
      expect(Validators.weightPercent('100.01'), isNotNull);
      expect(Validators.weightPercent('-3'), isNotNull);
      expect(Validators.weightPercent(''), 'Enter a number');
      expect(Validators.weightPercent('1e2'), 'Enter a number');
      expect(Validators.weightPercent('10.123'), 'At most 2 decimal places');
    });

    test('it may not be more than what is left', () {
      expect(Validators.weightPercent('40', remaining: 40), isNull);
      expect(
        Validators.weightPercent('40.01', remaining: 40),
        'Only 40% is left',
      );
      expect(Validators.weightPercent('5', remaining: 0), 'Only 0% is left');
    });
  });

  group('texts', () {
    test('the used and left hints', () {
      expect(weightUsedText(40), '40% of 100% used');
      expect(weightUsedText(12.5), '12.5% of 100% used');
      expect(weightLeftText(60), '60% left');
    });

    test('the grading badge', () {
      expect(gradingLabel(false, null), 'Ungraded');
      expect(gradingLabel(true, 25), 'Graded 25%');
      expect(gradingLabel(true, 12.5), 'Graded 12.5%');
      expect(gradingLabel(true, null), 'Graded');
    });
  });
}
