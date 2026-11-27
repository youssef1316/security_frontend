import 'package:flutter/material.dart';

import 'role_scaffold.dart';

/// A route that a later phase builds. The route is registered now, so later
/// phases only swap the page widget.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({super.key, required this.title, required this.phase});

  final String title;

  /// For example `F5`.
  final String phase;

  @override
  Widget build(BuildContext context) {
    return RoleScaffold(
      title: title,
      body: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text('This page is built in phase $phase.'),
      ),
    );
  }
}
