import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/paged.dart';
import '../../../../core/routing/role_scaffold.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/confirm_dialog.dart';
import '../../../announcements/announcements_strings.dart';
import '../../../announcements/domain/entities/announcement.dart';
import '../../../announcements/presentation/viewmodels/delete_global_announcement_view_model.dart';
import '../../../announcements/presentation/viewmodels/global_announcements_view_model.dart';
import '../../../announcements/presentation/widgets/announcement_card.dart';
import '../../../announcements/presentation/widgets/global_announcement_form_dialog.dart';
import '../../../announcements/presentation/widgets/paging_bar.dart';

/// `/admin/announcements`: the global announcements (newest first) with "New
/// global announcement" and Delete (after a confirm dialog). Title and body are
/// plain text.
class GlobalAnnouncementsAdminPage extends ConsumerWidget {
  const GlobalAnnouncementsAdminPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final announcements = ref.watch(globalAnnouncementsViewModelProvider);
    ref.listen(deleteGlobalAnnouncementViewModelProvider, (previous, next) {
      final message = next.errorMessage;
      if (message == null || message == previous?.errorMessage) return;
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(message)));
    });
    final busy = ref.watch(
      deleteGlobalAnnouncementViewModelProvider.select((s) => s.busy),
    );
    return RoleScaffold(
      title: AnnouncementsStrings.adminTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: () =>
                  unawaited(showGlobalAnnouncementFormDialog(context)),
              icon: const Icon(Icons.campaign_outlined),
              label: const Text(AnnouncementsStrings.newGlobalAnnouncement),
            ),
          ),
          const SizedBox(height: 12),
          AsyncValueView<Paged<Announcement>>(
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
                    AnnouncementCard(
                      announcement: item,
                      actions: [
                        TextButton.icon(
                          onPressed: busy
                              ? null
                              : () => _confirmDelete(context, ref, item),
                          icon: const Icon(Icons.delete_outline),
                          label: const Text(AnnouncementsStrings.delete),
                        ),
                      ],
                    ),
                  PagingBar(
                    page: page,
                    busy: announcements.isLoading,
                    onPageChanged: (p) => ref
                        .read(globalAnnouncementsViewModelProvider.notifier)
                        .goToPage(p),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Announcement announcement,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      title: AnnouncementsStrings.deleteTitle,
      message: AnnouncementsStrings.deleteGlobalMessage,
      confirmLabel: AnnouncementsStrings.delete,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final view = View.of(context);
    final direction = Directionality.of(context);
    await ref
        .read(deleteGlobalAnnouncementViewModelProvider.notifier)
        .delete(announcement.id);
    if (!context.mounted) return;
    if (ref.read(deleteGlobalAnnouncementViewModelProvider).errorMessage !=
        null) {
      return;
    }
    messenger?.showSnackBar(
      const SnackBar(content: Text(AnnouncementsStrings.deleted)),
    );
    unawaited(
      SemanticsService.sendAnnouncement(
        view,
        AnnouncementsStrings.deleted,
        direction,
      ),
    );
  }
}
