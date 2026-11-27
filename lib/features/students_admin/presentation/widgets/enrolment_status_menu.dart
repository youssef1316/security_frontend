import 'package:flutter/material.dart';

import '../../domain/entities/enrolment.dart';
import '../../domain/entities/enrolment_status.dart';
import '../../students_admin_strings.dart';

/// The "Change status" menu of one enrolment row. It offers only the moves
/// decision D11 allows from the current status (see
/// [EnrolmentStatus.allowedTargets]). A completed enrolment has no move: the
/// button is disabled and a tooltip says why. The server checks the move
/// again.
class EnrolmentStatusMenu extends StatelessWidget {
  const EnrolmentStatusMenu({
    super.key,
    required this.enrolment,
    required this.enabled,
    required this.onSelected,
  });

  final Enrolment enrolment;

  /// False while another change runs.
  final bool enabled;
  final ValueChanged<EnrolmentStatus> onSelected;

  @override
  Widget build(BuildContext context) {
    final targets = enrolment.status.allowedTargets;
    const icon = Icon(Icons.swap_horiz);
    const label = Text(StudentsAdminStrings.changeStatus);
    if (targets.isEmpty) {
      return Tooltip(
        message: StudentsAdminStrings.completedLocked,
        triggerMode: TooltipTriggerMode.tap,
        child: OutlinedButton.icon(onPressed: null, icon: icon, label: label),
      );
    }
    return MenuAnchor(
      menuChildren: [
        for (final target in targets)
          MenuItemButton(
            onPressed: enabled ? () => onSelected(target) : null,
            child: Text(StudentsAdminStrings.moveTo(target)),
          ),
      ],
      builder: (context, controller, child) => OutlinedButton.icon(
        onPressed: enabled
            ? () => controller.isOpen ? controller.close() : controller.open()
            : null,
        icon: icon,
        label: label,
      ),
    );
  }
}
