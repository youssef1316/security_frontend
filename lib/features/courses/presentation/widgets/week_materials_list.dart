import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_paths.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/confirm_dialog.dart';
import '../../../../core/ui/widgets/file_pick_field.dart';
import '../../../../core/ui/widgets/list_table.dart';
import '../../../../core/ui/widgets/paged_table.dart';
import '../../../../core/ui/widgets/status_chip.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/utils/week_groups.dart';
import '../../../assignments/assignments_providers.dart';
import '../../courses_strings.dart';
import '../../domain/entities/course_material.dart';
import '../viewmodels/delete_material_view_model.dart';
import '../viewmodels/delete_state.dart';
import '../viewmodels/materials_view_model.dart';
import '../viewmodels/set_material_visibility_view_model.dart';
import 'file_download_button.dart';
import 'hash_text.dart';
import 'offering_shell.dart';

/// The materials of one week ([week] 1 to 12, or null for "General") with
/// Download. Staff (TA, Lecturer) also get a Visibility chip (Hidden, Hidden
/// until, Visible) with a Hide/Show action, and Delete (soft) with a confirm
/// dialog, plus a SHA-256 column. A student sees none of that (the server never sends a student a
/// hidden material).
class WeekMaterialsList extends ConsumerWidget {
  const WeekMaterialsList({
    super.key,
    required this.offering,
    required this.week,
  });

  final OfferingContext offering;
  final int? week;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offeringId = offering.offeringId;
    final materials = ref.watch(materialsViewModelProvider(offeringId));
    final now = ref.watch(clockProvider)();
    final staff = offering.isStaff;
    void announceFailure(DeleteState? previous, DeleteState next) {
      final message = next.errorMessage;
      if (message == null || message == previous?.errorMessage) return;
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(message)));
    }

    ref.listen(deleteMaterialViewModelProvider(offeringId), announceFailure);
    ref.listen(
      setMaterialVisibilityViewModelProvider(offeringId),
      announceFailure,
    );
    return AsyncValueView<List<CourseMaterial>>(
      value: materials,
      onRetry: () => ref.invalidate(materialsViewModelProvider(offeringId)),
      data: (all) => ListTable<CourseMaterial>(
        emptyText: CoursesStrings.noWeekMaterials,
        items: itemsInWeek(
          all,
          (m) => m.weekNumber,
          week,
          weekCount: offering.summary.weekCount,
        ),
        columns: [
          PagedColumn(
            'Title',
            (m) => ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(m.title),
            ),
          ),
          PagedColumn('Type', (m) => Text(m.contentType)),
          PagedColumn(
            'Size',
            (m) => Text(formatFileSize(m.sizeBytes)),
            numeric: true,
          ),
          PagedColumn('Uploaded', (m) => Text(formatDate(m.createdAt))),
          // Staff only: students are not shown the hash.
          if (staff) PagedColumn('SHA-256', (m) => HashText(m.sha256)),
          // Staff only: students never get a hidden material.
          if (staff)
            PagedColumn(
              CoursesStrings.visibilityColumn,
              (m) => _visibilityChip(m, now),
            ),
        ],
        rowActions: (m) => [
          FileDownloadButton(
            fileLabel: m.title,
            pathBuilder: () => ApiPaths.materialDownload(m.offeringId, m.id),
          ),
          if (staff)
            TextButton.icon(
              onPressed: () => _toggleVisibility(context, ref, m),
              icon: Icon(m.isHidden ? Icons.visibility : Icons.visibility_off),
              label: Text(
                m.isHidden
                    ? CoursesStrings.showAction
                    : CoursesStrings.hideAction,
              ),
            ),
          if (staff)
            TextButton.icon(
              onPressed: () => _confirmDelete(context, ref, m),
              icon: const Icon(Icons.delete_outline),
              label: const Text(CoursesStrings.deleteMaterial),
            ),
        ],
      ),
    );
  }
}

/// The staff "Visibility" cell: Hidden (by staff), "Hidden until ..." (a
/// future `visibleFrom`) or Visible.
Widget _visibilityChip(CourseMaterial m, DateTime now) {
  if (m.isHidden) {
    return const StatusChip(
      CoursesStrings.hiddenChip,
      tone: StatusTone.warning,
    );
  }
  if (_isScheduled(m, now)) {
    return StatusChip(
      '${CoursesStrings.hiddenUntil} ${formatDateTime(m.visibleFrom!)}',
      tone: StatusTone.warning,
    );
  }
  return const StatusChip(CoursesStrings.visibleChip, tone: StatusTone.success);
}

Future<void> _toggleVisibility(
  BuildContext context,
  WidgetRef ref,
  CourseMaterial material,
) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final view = View.of(context);
  final direction = Directionality.of(context);
  final hide = !material.isHidden;
  final ok = await ref
      .read(
        setMaterialVisibilityViewModelProvider(material.offeringId).notifier,
      )
      .setHidden(material.id, hidden: hide);
  if (!ok) return;
  final message = hide
      ? CoursesStrings.materialHidden
      : CoursesStrings.materialShown;
  messenger?.showSnackBar(SnackBar(content: Text(message)));
  unawaited(SemanticsService.sendAnnouncement(view, message, direction));
}

bool _isScheduled(CourseMaterial m, DateTime now) {
  final from = m.visibleFrom;
  return from != null && from.isAfter(now);
}

Future<void> _confirmDelete(
  BuildContext context,
  WidgetRef ref,
  CourseMaterial material,
) async {
  final confirmed = await showConfirmDialog(
    context,
    title: CoursesStrings.deleteMaterialTitle,
    message: CoursesStrings.deleteMaterialMessage,
    confirmLabel: CoursesStrings.deleteMaterial,
    destructive: true,
  );
  if (!confirmed || !context.mounted) return;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final view = View.of(context);
  final direction = Directionality.of(context);
  final notifier = ref.read(
    deleteMaterialViewModelProvider(material.offeringId).notifier,
  );
  await notifier.delete(material.id);
  if (!context.mounted) return;
  final failed =
      ref
          .read(deleteMaterialViewModelProvider(material.offeringId))
          .errorMessage !=
      null;
  if (failed) return;
  messenger?.showSnackBar(
    const SnackBar(content: Text(CoursesStrings.materialDeleted)),
  );
  unawaited(
    SemanticsService.sendAnnouncement(
      view,
      CoursesStrings.materialDeleted,
      direction,
    ),
  );
}
