import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../announcements_strings.dart';
import '../../domain/entities/announcement.dart';
import '../viewmodels/global_announcements_view_model.dart';
import 'announcement_card.dart';

/// The newest announcements, compact, with a "See all" link. Landing pages of
/// later phases put this panel at the top.
class LatestAnnouncementsPanel extends ConsumerWidget {
  const LatestAnnouncementsPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latest = ref.watch(latestAnnouncementsViewModelProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                AnnouncementsStrings.latest,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            TextButton(
              onPressed: () => context.go(Routes.announcements),
              child: const Text(AnnouncementsStrings.seeAll),
            ),
          ],
        ),
        AsyncValueView<List<Announcement>>(
          value: latest,
          onRetry: () => ref.invalidate(latestAnnouncementsViewModelProvider),
          data: (items) => items.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(AnnouncementsStrings.empty),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final item in items)
                      AnnouncementCard(announcement: item, compact: true),
                  ],
                ),
        ),
      ],
    );
  }
}
