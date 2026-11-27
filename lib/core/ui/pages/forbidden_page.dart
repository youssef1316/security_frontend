import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../features/auth/auth_strings.dart';
import '../../auth/session_controller.dart';
import '../../auth/session_state.dart';
import '../../routing/role_guard.dart';
import '../../routing/role_scaffold.dart';
import '../../routing/routes.dart';

/// `/403`: the signed-in user may not open that page.
class ForbiddenPage extends ConsumerWidget {
  const ForbiddenPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);
    final landing = session is SessionSignedIn
        ? landingFor(session.user)
        : Routes.login;
    // A user with no known role has nowhere to go: only sign out.
    final noRole = landing == Routes.forbidden;
    return RoleScaffold(
      title: 'No access',
      body: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You do not have permission to open this page.',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            if (noRole)
              OutlinedButton(
                onPressed: () =>
                    ref.read(sessionControllerProvider.notifier).logout(),
                child: const Text(AuthStrings.signOut),
              )
            else
              FilledButton(
                onPressed: () => context.go(landing),
                child: Text(
                  session is SessionSignedIn
                      ? 'Go to your start page'
                      : 'Go to sign in',
                ),
              ),
          ],
        ),
      ),
    );
  }
}
