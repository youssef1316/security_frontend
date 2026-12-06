import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/widgets/error_text.dart';
import '../../admin_strings.dart';
import '../../domain/accounts_scope.dart';
import '../../domain/admin_rules.dart';
import '../../domain/entities/admin_user.dart';
import '../viewmodels/user_profile_view_model.dart';
import 'department_dropdown.dart';

/// The profile form of one user: full name, university ID and department.
/// Only the changed fields are sent. The page gives this widget a key made of
/// the saved values, so a saved profile resets the form.
class UserProfileSection extends ConsumerStatefulWidget {
  const UserProfileSection({
    super.key,
    required this.user,
    this.scope = AccountsScope.admin,
  });

  final AdminUser user;
  final AccountsScope scope;

  @override
  ConsumerState<UserProfileSection> createState() => _UserProfileSectionState();
}

class _UserProfileSectionState extends ConsumerState<UserProfileSection> {
  late final TextEditingController _name = TextEditingController(
    text: widget.user.fullName,
  );
  late final TextEditingController _universityId = TextEditingController(
    text: widget.user.universityId ?? '',
  );
  late String? _departmentId = widget.user.departmentId;

  @override
  void dispose() {
    _name.dispose();
    _universityId.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final provider = userProfileViewModelProvider(
      widget.user.id,
      scope: widget.scope,
    );
    final messenger = ScaffoldMessenger.maybeOf(context);
    final saved = await ref
        .read(provider.notifier)
        .save(
          widget.user,
          fullName: _name.text,
          universityId: _universityId.text,
          departmentId: _departmentId,
        );
    if (!saved || !mounted) return;
    messenger?.showSnackBar(
      const SnackBar(content: Text(AdminStrings.profileSaved)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = userProfileViewModelProvider(
      widget.user.id,
      scope: widget.scope,
    );
    final state = ref.watch(provider);
    final notifier = ref.read(provider.notifier);
    final busy = state.submitting;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _name,
          enabled: !busy,
          maxLength: fullNameMaxLength,
          onChanged: (_) => notifier.clearFieldError('fullName'),
          decoration: InputDecoration(
            labelText: AdminStrings.fullNameLabel,
            errorText: state.fullNameError,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _universityId,
          enabled: !busy,
          autocorrect: false,
          enableSuggestions: false,
          maxLength: universityIdMaxLength,
          onChanged: (_) => notifier.clearFieldError('universityId'),
          decoration: InputDecoration(
            labelText: AdminStrings.universityIdLabel,
            helperText: AdminStrings.universityIdHelp,
            helperMaxLines: 2,
            errorText: state.universityIdError,
          ),
        ),
        const SizedBox(height: 8),
        if (widget.scope.hasDepartmentList)
          DepartmentDropdown(
            value: _departmentId,
            enabled: !busy,
            // A department that is set can only be replaced.
            allowNone: widget.user.departmentId == null,
            errorText: state.departmentError,
            onChanged: (id) {
              notifier.clearFieldError('department');
              setState(() => _departmentId = id);
            },
          ),
        if (state.errorMessage != null) ...[
          const SizedBox(height: 12),
          ErrorText(state.errorMessage!),
        ],
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
            onPressed: busy ? null : () => unawaited(_save()),
            child: Text(busy ? AdminStrings.saving : AdminStrings.save),
          ),
        ),
      ],
    );
  }
}
