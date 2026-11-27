import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_paths.dart';
import '../../../../core/network/paged.dart';
import '../../../../core/ui/widgets/async_value_view.dart';
import '../../../../core/ui/widgets/confirm_dialog.dart';
import '../../../../core/ui/widgets/file_pick_field.dart';
import '../../../../core/ui/widgets/paged_table.dart';
import '../../../../core/ui/widgets/status_chip.dart';
import '../../../../core/utils/date_format.dart';
import '../../../assignments/assignments_providers.dart';
import '../../courses_strings.dart';
import '../../domain/entities/course_material.dart';
import '../viewmodels/delete_material_view_model.dart';
import '../viewmodels/materials_view_model.dart';
import '../widgets/file_download_button.dart';
import '../widgets/hash_text.dart';
import '../widgets/material_upload_dialog.dart';
import '../widgets/offering_shell.dart';

/// `/offerings/:offeringId/materials`: the materials list with Download.
/// Staff (TA, Lecturer) also get "Upload material", a "Hidden until" chip for
/// a material that is not visible to students yet, and Delete (soft) with a
/// confirm dialog. A student sees none of that.
class MaterialsPage extends StatelessWidget {
  const MaterialsPage({super.key, required this.offeringId});

  final String offeringId;

  @override
  Widget build(BuildContext context) {
    return OfferingShell(
      offeringId: offeringId,
      tab: OfferingTab.materials,
      actionsBuilder: (offering) => [
        if (offering.isStaff)
          Builder(
            builder: (context) => FilledButton.icon(
              onPressed: () => unawaited(
                showMaterialUploadDialog(
                  context,
                  offeringId: offering.offeringId,
                ),
              ),
              icon: const Icon(Icons.upload_file),
              label: const Text(CoursesStrings.uploadMaterial),
            ),
          ),
      ],
      builder: (context, offering) => _MaterialsList(offering: offering),
    );
  }
}

class _MaterialsList extends ConsumerWidget {
  const _MaterialsList({required this.offering});

  final OfferingContext offering;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offeringId = offering.offeringId;
    final materials = ref.watch(materialsViewModelProvider(offeringId));
    final now = ref.watch(clockProvider)();
    final staff = offering.isStaff;
    ref.listen(deleteMaterialViewModelProvider(offeringId), (previous, next) {
      final message = next.errorMessage;
      if (message == null || message == previous?.errorMessage) return;
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(message)));
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AsyncValueView<Paged<CourseMaterial>>(
          value: materials,
          onRetry: () => ref.invalidate(materialsViewModelProvider(offeringId)),
          data: (page) => PagedTable<CourseMaterial>(
            emptyText: CoursesStrings.noMaterials,
            page: page,
            onPageChanged: (p) => ref
                .read(materialsViewModelProvider(offeringId).notifier)
                .goToPage(p),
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
              PagedColumn('SHA-256', (m) => HashText(m.sha256)),
              // Staff only: students never get a hidden material.
              if (staff)
                PagedColumn(
                  'Visibility',
                  (m) => _isHidden(m, now)
                      ? StatusChip(
                          '${CoursesStrings.hiddenUntil} '
                          '${formatDateTime(m.visibleFrom!)}',
                          tone: StatusTone.warning,
                        )
                      : const SizedBox.shrink(),
                ),
            ],
            rowActions: (m) => [
              FileDownloadButton(
                fileLabel: m.title,
                pathBuilder: () =>
                    ApiPaths.materialDownload(m.offeringId, m.id),
              ),
              if (staff)
                TextButton.icon(
                  onPressed: () => _confirmDelete(context, ref, m),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text(CoursesStrings.deleteMaterial),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          CoursesStrings.downloadHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

bool _isHidden(CourseMaterial m, DateTime now) {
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
