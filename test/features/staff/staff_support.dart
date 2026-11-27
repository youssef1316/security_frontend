import 'dart:async';
import 'dart:typed_data';

// The tests need the XFile type of PlatformFile (a transitive package).
// ignore: depend_on_referenced_packages
import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/role.dart';
import 'package:frontend/core/ui/widgets/file_pick_field.dart';
import 'package:frontend/features/auth/domain/entities/app_user.dart';

import '../../support/harness.dart';
import '../student_support.dart';

/// A picked file for tests (PlatformFile is a `base` class).
base class FakePickedFile extends PlatformFile {
  FakePickedFile(this.name, this._bytes);

  @override
  final String name;
  final Uint8List _bytes;

  @override
  Uri get uri => Uri.parse('memory://$name');

  @override
  XFile get xFile => throw UnimplementedError();

  @override
  int? lengthSync() => _bytes.length;

  @override
  Future<int?> length() async => _bytes.length;

  @override
  Future<Uint8List> readAsBytes() async => _bytes;

  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(_bytes);
}

/// Picks [name] in the one `FilePickField` on screen.
void pickFile(
  WidgetTester tester,
  String name, {
  String content = '%PDF-1.4 x',
}) {
  tester
      .widget<FilePickField>(find.byType(FilePickField))
      .onChanged(FakePickedFile(name, Uint8List.fromList(content.codeUnits)));
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The text field with this label (the label is the `labelText`).
Finder field(String label) => find.widgetWithText(TextFormField, label).first;

/// The dialog's button (not a button of the page under it).
Finder dialogButton(String label) => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.widgetWithText(FilledButton, label),
);

AppUser lecturerOf(String offeringId) =>
    staffUser(offeringId, role: Role.lecturer);

AppUser taOf(String offeringId) => staffUser(offeringId, role: Role.ta);

/// A Course Director: a global role and no role on the offering.
AppUser directorUser() => makeUser(global: const {Role.courseDirector});

/// A student of the offering.
AppUser studentUser() => makeUser(global: const {Role.student});

/// The staff list for an offering (`GET /api/staff/offerings`).
FakeOfferingRepository staffOfferings({
  List<String> roles = const ['Lecturer'],
}) => FakeOfferingRepository(
  staff: [offering('o1', roles: roles)],
  student: [offering('o1')],
);
