import 'package:flutter/material.dart';

import '../../../../core/utils/date_format.dart';
import '../../announcements_strings.dart';
import '../../domain/entities/announcement.dart';

/// One announcement. Title and body are server text: they are shown with
/// `Text` only, so markup such as `<b>x</b>` stays literal.
class AnnouncementCard extends StatelessWidget {
  const AnnouncementCard({
    super.key,
    required this.announcement,
    this.compact = false,
    this.actions = const [],
  });

  final Announcement announcement;

  /// Shortens the body to a few lines.
  final bool compact;

  /// Buttons under the text (for example Delete for staff). None by default.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(announcement.title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              '${announcement.authorName ?? AnnouncementsStrings.unknownAuthor}'
              ' · ${formatDateTime(announcement.publishedAt)}',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Text(
              announcement.body,
              maxLines: compact ? 3 : null,
              overflow: compact ? TextOverflow.ellipsis : null,
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(spacing: 8, runSpacing: 8, children: actions),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
