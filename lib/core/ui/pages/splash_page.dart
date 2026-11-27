import 'package:flutter/material.dart';

/// Shown while `GET /api/me` has not answered yet.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(semanticsLabel: 'Loading'),
            SizedBox(height: 16),
            Text('Loading SecureLearn…'),
          ],
        ),
      ),
    );
  }
}
