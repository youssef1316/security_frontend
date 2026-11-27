import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/paged.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/confirm_dialog.dart';
import '../../../courses/presentation/widgets/offering_shell.dart';
import '../../announcements_strings.dart';
import '../../domain/entities/announcement.dart';
import '../viewmodels/delete_announcement_view_model.dart';
import '../viewmodels/offering_announcements_view_model.dart';
import '../widgets/announcement_form_dialog.dart';
import '../widgets/announcement_card.dart';
import '../widgets/paging_bar.dart';

/// `/offerings/:offeringId/announcements`: newest first. Title, body and
/// author are shown as plain text. Staff (TA, Lecturer) also get "New
/// announcement" and Delete (with a confirm dialog).
class OfferingAnnouncementsPage extends StatelessWidget {
  const OfferingAnnouncementsPage({super.key, required this.offeringId});

  final String offeringId;

  @override
  Widget build(BuildContext context) {
    return OfferingShell(
      offeringId: offeringId,
      tab: OfferingTab.announcements,
      actionsBuilder: (offering) => [
        if (offering.isStaff)
          Builder(
            builder: (context) => FilledButton.icon(
              onPressed: () => unawaited(
                showAnnouncementFormDialog(
                  context,
                  offeringId: offering.offeringId,
                ),
              ),
              icon: const Icon(Icons.campaign_outlined),
              label: const Text(AnnouncementsStrings.newAnnouncement),
            ),
          ),
      ],
      builder: (context, offering) => _OfferingAnnouncementsList(
        offeringId: offering.offeringId,
        staff: offering.isStaff,
      ),
    );
  }
}

class _OfferingAnnouncementsList extends ConsumerWidget {
  const _OfferingAnnouncementsList({
    required this.offeringId,
    required this.staff,
  });

  final String offeringId;
  final bool staff;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final announcements = ref.watch(
      offeringAnnouncementsViewModelProvider(offeringId),
    );
    ref.listen(deleteAnnouncementViewModelProvider(offeringId), (
      previous,
      next,
    ) {
      final message = next.errorMessage;
      if (message == null || message == previous?.errorMessage) return;
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(message)));
    });
    return AsyncValueView<Paged<Announcement>>(
      value: announcements,
      onRetry: () =>
          ref.invalidate(offeringAnnouncementsViewModelProvider(offeringId)),
      data: (page) {
        if (page.items.isEmpty && page.totalCount == 0) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text(AnnouncementsStrings.offeringEmpty)),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in page.items)
              AnnouncementCard(
                announcement: item,
                actions: [
                  if (staff)
                    TextButton.icon(
                      onPressed: () =>
                          _confirmDelete(context, ref, offeringId, item),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text(AnnouncementsStrings.delete),
                    ),
                ],
              ),
            PagingBar(
              page: page,
              busy: announcements.isLoading,
              onPageChanged: (p) => ref
                  .read(
                    offeringAnnouncementsViewModelProvider(offeringId).notifier,
                  )
                  .goToPage(p),
            ),
          ],
        );
      },
    );
  }
}

Future<void> _confirmDelete(
  BuildContext context,
  WidgetRef ref,
  String offeringId,
  Announcement announcement,
) async {
  final confirmed = await showConfirmDialog(
    context,
    title: AnnouncementsStrings.deleteTitle,
    message: AnnouncementsStrings.deleteMessage,
    confirmLabel: AnnouncementsStrings.delete,
    destructive: true,
  );
  if (!confirmed || !context.mounted) return;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final view = View.of(context);
  final direction = Directionality.of(context);
  await ref
      .read(deleteAnnouncementViewModelProvider(offeringId).notifier)
      .delete(announcement.id);
  if (!context.mounted) return;
  final failed =
      ref.read(deleteAnnouncementViewModelProvider(offeringId)).errorMessage !=
      null;
  if (failed) return;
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
