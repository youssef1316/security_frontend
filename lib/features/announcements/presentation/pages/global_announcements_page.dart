import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/paged.dart';
import '../../../../core/routing/role_scaffold.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../announcements_strings.dart';
import '../../domain/entities/announcement.dart';
import '../viewmodels/global_announcements_view_model.dart';
import '../widgets/announcement_card.dart';

/// `/announcements`: the global announcements, read only, newest first.
class GlobalAnnouncementsPage extends ConsumerWidget {
  const GlobalAnnouncementsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final announcements = ref.watch(globalAnnouncementsViewModelProvider);
    final notifier = ref.read(globalAnnouncementsViewModelProvider.notifier);
    return RoleScaffold(
      title: AnnouncementsStrings.title,
      body: AsyncValueView<Paged<Announcement>>(
        value: announcements,
        onRetry: () => ref.invalidate(globalAnnouncementsViewModelProvider),
        data: (page) {
          if (page.items.isEmpty && page.totalCount == 0) {
            return const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text(AnnouncementsStrings.empty)),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final item in page.items)
                AnnouncementCard(announcement: item),
              if (page.totalPages > 1)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Previous page',
                      onPressed: page.hasPrevious && !announcements.isLoading
                          ? () => notifier.goToPage(page.page - 1)
                          : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text('Page ${page.page} of ${page.totalPages}'),
                    IconButton(
                      tooltip: 'Next page',
                      onPressed: page.hasNext && !announcements.isLoading
                          ? () => notifier.goToPage(page.page + 1)
                          : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}
