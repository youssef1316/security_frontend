import 'package:flutter/material.dart';

import '../../error/failure_messages.dart';
import '../widgets/error_text.dart';

/// The first `GET /api/me` failed with a network or 5xx error. The user is not
/// signed out: Retry asks again.
class ServerUnavailablePage extends StatelessWidget {
  const ServerUnavailablePage({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Cannot reach the server',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const ErrorText(networkMessage),
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ),
        ),
      ),
    );
  }
}
