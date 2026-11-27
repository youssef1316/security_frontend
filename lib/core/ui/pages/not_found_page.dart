import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../routing/role_scaffold.dart';
import '../../routing/routes.dart';

/// Shown by the router for a path that is not a route.
class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleScaffold(
      title: 'Page not found',
      body: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This page does not exist.',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.go(Routes.home),
              child: const Text('Go to the start page'),
            ),
          ],
        ),
      ),
    );
  }
}
