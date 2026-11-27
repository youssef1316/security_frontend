import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/session_controller.dart';
import '../../../../core/auth/session_state.dart';
import '../../../../core/routing/role_scaffold.dart';
import '../../../../core/routing/routes.dart';
import '../../guidance_strings.dart';

/// `/security-guidance`: public, static text. No external links.
class SecurityGuidancePage extends ConsumerWidget {
  const SecurityGuidancePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);
    final theme = Theme.of(context);
    return RoleScaffold(
      title: GuidanceStrings.title,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(GuidanceStrings.intro),
          const SizedBox(height: 16),
          for (final (heading, text) in GuidanceStrings.sections) ...[
            Semantics(
              header: true,
              child: Text(heading, style: theme.textTheme.titleMedium),
            ),
            const SizedBox(height: 4),
            Text(text),
            const SizedBox(height: 16),
          ],
          if (session is SessionSignedOut)
            OutlinedButton(
              onPressed: () => context.go(Routes.login),
              child: const Text('Back to sign in'),
            )
          else if (session is SessionSignedIn &&
              session.user.mustChangePassword)
            OutlinedButton(
              onPressed: () => context.go(Routes.changePassword),
              child: const Text('Back to change password'),
            ),
        ],
      ),
    );
  }
}
