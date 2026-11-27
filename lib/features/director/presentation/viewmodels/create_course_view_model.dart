import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_messages.dart';
import '../../../../core/error/result.dart';
import '../../../../core/validation/validators.dart';
import '../../director_providers.dart';
import '../../director_strings.dart';
import '../../domain/director_rules.dart';
import '../../domain/entities/course.dart';

part 'create_course_view_model.freezed.dart';
part 'create_course_view_model.g.dart';

@freezed
abstract class CreateCourseState with _$CreateCourseState {
  const factory CreateCourseState({
    /// True from the press of Create until the answer. Create is disabled.
    @Default(false) bool submitting,
    String? codeError,
    String? titleError,
    String? creditsError,
    String? descriptionError,
    String? departmentError,
    String? programmeError,

    /// A general message (403, 429, network, server).
    String? errorMessage,

    /// The id of the new course (`201`): the page goes to "Create offering".
    String? createdCourseId,
  }) = _CreateCourseState;
}

/// Creates a course (`POST /api/courses`). There is no course list (B2), so
/// the page goes straight to "Create offering" for the new course.
@riverpod
class CreateCourseViewModel extends _$CreateCourseViewModel {
  @override
  CreateCourseState build() => const CreateCourseState();

  /// Checks the fields (early feedback only, the server checks again) and
  /// sends them. The code is trimmed and made upper case here (the server
  /// stores it upper case). A second call while a save runs is ignored.
  Future<void> submit({
    required String code,
    required String title,
    required String creditsText,
    required String description,
    required String? departmentId,
    required String? programmeId,
  }) async {
    if (state.submitting) return;
    final cleanCode = code.trim().toUpperCase();
    final cleanTitle = title.trim();
    final cleanDescription = description.trim();
    final codeError = Validators.courseCode(cleanCode);
    final titleError =
        Validators.required(cleanTitle, 'Title') ??
        Validators.maxLen(cleanTitle, courseTitleMaxLength);
    final creditsError = Validators.credits(creditsText);
    final descriptionError = Validators.maxLen(
      cleanDescription,
      courseDescriptionMaxLength,
    );
    final departmentError = departmentId == null
        ? DirectorStrings.departmentRequired
        : null;
    if (codeError != null ||
        titleError != null ||
        creditsError != null ||
        descriptionError != null ||
        departmentError != null ||
        departmentId == null) {
      state = CreateCourseState(
        codeError: codeError,
        titleError: titleError,
        creditsError: creditsError,
        descriptionError: descriptionError,
        departmentError: departmentError,
      );
      return;
    }
    final input = CourseInput(
      code: cleanCode,
      title: cleanTitle,
      credits: int.parse(creditsText.trim()),
      description: cleanDescription.isEmpty ? null : cleanDescription,
      departmentId: departmentId,
      programmeId: programmeId,
    );
    state = const CreateCourseState(submitting: true);
    final link = ref.keepAlive();
    try {
      final result = await ref.read(createCourseProvider)(input);
      if (!ref.mounted) return;
      switch (result) {
        case Ok(:final value):
          state = CreateCourseState(createdCourseId: value.id);
        case Err(:final failure):
          state = _failed(failure);
      }
    } finally {
      link.close();
    }
  }

  CreateCourseState _failed(Failure failure) {
    if (failure is ConflictFailure) {
      return const CreateCourseState(codeError: DirectorStrings.codeTaken);
    }
    String? code;
    String? title;
    String? credits;
    String? description;
    String? department;
    String? programme;
    if (failure is ValidationFailure) {
      code = messageFor(failure, 'code');
      title = messageFor(failure, 'title');
      credits = messageFor(failure, 'credits');
      description = messageFor(failure, 'description');
      department = messageFor(failure, 'departmentId');
      programme = messageFor(failure, 'programmeId');
    }
    final hasField =
        code != null ||
        title != null ||
        credits != null ||
        description != null ||
        department != null ||
        programme != null;
    return CreateCourseState(
      codeError: code,
      titleError: title,
      creditsError: credits,
      descriptionError: description,
      departmentError: department,
      programmeError: programme,
      errorMessage: hasField ? null : failure.userMessage,
    );
  }
}
