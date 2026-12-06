import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../error/failure.dart';
import '../../error/failure_messages.dart';
import '../motion.dart';
import 'error_text.dart';

/// Shown for any error that is not a [Failure]. Never `error.toString()`.
const String genericErrorMessage = 'Something went wrong.';

/// Loading, error (with an optional retry) or data for an [AsyncValue].
///
/// Data fades in when it first arrives ([FadeIn], incoming only: the spinner
/// is gone at once, never kept alive during the fade).
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    super.key,
    required this.value,
    required this.data,
    this.onRetry,
  });

  final AsyncValue<T> value;
  final Widget Function(T) data;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    // Show the old data while a refresh runs; show an error otherwise.
    if (value.hasValue && !value.hasError) {
      return FadeIn(child: data(value.requireValue));
    }
    if (value.hasError) {
      final error = value.error;
      final message = error is Failure
          ? error.userMessage
          : genericErrorMessage;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ErrorText(message),
              if (onRetry != null) ...[
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: onRetry,
                  child: const Text('Try again'),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: SizedBox.square(
          dimension: 28,
          child: CircularProgressIndicator(semanticsLabel: 'Loading'),
        ),
      ),
    );
  }
}
