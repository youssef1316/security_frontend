import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure_messages.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/ui/widgets/error_text.dart';
import '../../courses_strings.dart';

/// "This item was not found or you do not have access to it." for an offering
/// that is not in the user's list (withdrawn, not linked, wrong id).
class OfferingNotFoundView extends StatelessWidget {
  const OfferingNotFoundView({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ErrorText(notFoundMessage),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => context.go(Routes.myCourses),
              child: const Text(CoursesStrings.backToCourses),
            ),
          ],
        ),
      ),
    );
  }
}
