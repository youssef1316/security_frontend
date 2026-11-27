import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/auth/session_state.dart';
import 'package:frontend/core/config/app_config.dart';
import 'package:frontend/features/submissions/domain/entities/upload_file.dart';
import 'package:frontend/features/submissions/presentation/viewmodels/assignment_attempts_view_model.dart';
import 'package:frontend/features/submissions/presentation/viewmodels/submit_view_model.dart';

import '../../core/network/support.dart';
import '../../support/harness.dart';

const _receipt =
    '{"id":"s1","offeringId":"o1","assignmentId":"a1",'
    '"assignmentTitle":"Essay","attemptNo":2,"originalFilename":"essay.pdf",'
    '"contentType":"application/pdf","sizeBytes":13,"sha256":"abcdef0123456789",'
    '"submittedAt":"2026-11-20T08:30:00+00:00","isLate":true}';

UploadFile _file({
  String name = 'essay.pdf',
  String content = '%PDF-1.4 data',
  int? size,
  Future<Uint8List> Function()? read,
}) => UploadFile(
  name: name,
  size: size ?? content.length,
  readBytes: read ?? () async => Uint8List.fromList(content.codeUnits),
);

Harness _harness(FutureOr<Reply> Function(Recorded) handler) {
  final h = Harness(initial: SessionSignedIn(makeUser()), handler: handler);
  addTearDown(h.dispose);
  return h;
}

final _provider = submitViewModelProvider('o1', 'a1');

void main() {
  late List<SubmitState> states;

  Future<SubmitViewModel> start(Harness h) async {
    states = [];
    final sub = h.container.listen(_provider, (_, next) => states.add(next));
    addTearDown(sub.close);
    return h.container.read(_provider.notifier);
  }

  test('idle, then uploading with progress, then the receipt', () async {
    final gate = Completer<void>();
    final h = _harness((r) async {
      if (r.method == 'POST') {
        await gate.future;
        return const Reply(201, _receipt);
      }
      return const Reply(404);
    });
    final vm = await start(h);
    expect(h.container.read(_provider), const SubmitState());

    final running = vm.submit(_file(), readOnly: false);
    await settle();
    var state = h.container.read(_provider);
    expect(state.uploading, isTrue);
    expect(state.receipt, isNull);
    // The whole body was sent, so the bar is full while the server answers.
    expect(state.progress, 1.0);

    gate.complete();
    await running;
    state = h.container.read(_provider);
    expect(state.uploading, isFalse);
    expect(state.receipt?.attemptNo, 2);
    expect(state.receipt?.isLate, isTrue);
    expect(state.fileError, isNull);
    expect(state.errorMessage, isNull);
    // idle -> uploading -> progress -> receipt, in this order.
    expect(states.first.uploading, isTrue);
    expect(states.last.receipt, isNotNull);
  });

  test('a second submit while uploading is ignored', () async {
    final gate = Completer<void>();
    final h = _harness((r) async {
      if (r.method == 'POST') {
        await gate.future;
        return const Reply(201, _receipt);
      }
      return const Reply(404);
    });
    final vm = await start(h);
    final a = vm.submit(_file(), readOnly: false);
    await settle();
    final b = vm.submit(_file(), readOnly: false);
    gate.complete();
    await Future.wait([a, b]);
    expect(
      h.requests('POST', '/api/offerings/o1/assignments/a1/submissions'),
      hasLength(1),
    );
  });

  test('FormData has exactly one file part and no other fields', () async {
    final h = _harness((r) => const Reply(201, _receipt));
    final vm = await start(h);
    await vm.submit(_file(name: 'essay.pdf'), readOnly: false);
    final post = h
        .requests('POST', '/api/offerings/o1/assignments/a1/submissions')
        .single;
    expect(post.header('content-type'), startsWith('multipart/form-data'));
    final dispositions = RegExp(
      r'content-disposition: form-data; name="([^"]*)"(; filename="([^"]*)")?',
      caseSensitive: false,
    ).allMatches(post.body).toList();
    expect(dispositions, hasLength(1));
    expect(dispositions.single.group(1), 'file');
    expect(dispositions.single.group(3), 'essay.pdf');
    // The CSRF token is sent with the POST.
    expect(post.header('x-xsrf-token'), isNotNull);
  });

  test('upload.signature_mismatch is a field error', () async {
    final h = _harness(
      (r) => const Reply(
        400,
        '{"status":400,"code":"upload.signature_mismatch",'
        '"errors":{"file":["raw server text"]}}',
      ),
    );
    final vm = await start(h);
    await vm.submit(_file(), readOnly: false);
    final state = h.container.read(_provider);
    expect(state.fileError, 'The file content does not match its type.');
    expect(state.errorMessage, isNull);
    expect(state.uploading, isFalse);
    expect(state.receipt, isNull);
  });

  test('another 400 without an upload code is never shown raw', () async {
    final h = _harness(
      (r) => const Reply(
        400,
        '{"status":400,"errors":{"file":["<b>raw server text</b>"]}}',
      ),
    );
    final vm = await start(h);
    await vm.submit(_file(), readOnly: false);
    final state = h.container.read(_provider);
    expect(state.fileError, isNull);
    expect(state.errorMessage, 'Please check the highlighted fields.');
  });

  test('413 shows the too-large message under the file', () async {
    final h = _harness((r) => const Reply(413));
    final vm = await start(h);
    await vm.submit(_file(), readOnly: false);
    expect(
      h.container.read(_provider).fileError,
      'The file is too large (maximum 25 MB).',
    );
  });

  test('429, 403 and 404 show the generic messages', () async {
    for (final (reply, text) in <(Reply, String)>[
      (
        const Reply(429),
        'Too many attempts. Please wait a minute and try again.',
      ),
      (const Reply(403), 'You do not have permission to do this.'),
      (
        const Reply(404),
        'This item was not found or you do not have access to it.',
      ),
    ]) {
      final h = _harness((r) => reply);
      final vm = await start(h);
      await vm.submit(_file(), readOnly: false);
      final state = h.container.read(_provider);
      expect(state.errorMessage, text, reason: '${reply.status}');
      expect(state.fileError, isNull);
      expect(state.uploading, isFalse);
    }
  });

  test('read-only: the submit is refused locally, no request', () async {
    final h = _harness((r) => const Reply(201, _receipt));
    final vm = await start(h);
    await vm.submit(_file(), readOnly: true);
    expect(
      h.container.read(_provider).errorMessage,
      'This course is completed. You can no longer submit.',
    );
    expect(h.adapter.requests.where((r) => r.method == 'POST'), isEmpty);
  });

  test(
    'no file, a bad type and an oversized file are refused locally',
    () async {
      final h = _harness((r) => const Reply(201, _receipt));
      final vm = await start(h);

      await vm.submit(null, readOnly: false);
      expect(h.container.read(_provider).fileError, 'Choose a file.');

      await vm.submit(_file(name: 'run.exe'), readOnly: false);
      expect(
        h.container.read(_provider).fileError,
        startsWith('This file type is not allowed.'),
      );

      await vm.submit(
        _file(size: AppConfig.maxUploadBytes + 1),
        readOnly: false,
      );
      expect(
        h.container.read(_provider).fileError,
        'The file is too large (maximum 25 MB).',
      );
      expect(h.adapter.requests.where((r) => r.method == 'POST'), isEmpty);
    },
  );

  test('a file that cannot be read shows a message, no request', () async {
    final h = _harness((r) => const Reply(201, _receipt));
    final vm = await start(h);
    await vm.submit(
      _file(read: () async => throw StateError('gone')),
      readOnly: false,
    );
    final state = h.container.read(_provider);
    expect(state.fileError, 'The file could not be read. Choose it again.');
    expect(state.uploading, isFalse);
    expect(h.adapter.requests.where((r) => r.method == 'POST'), isEmpty);
  });

  test(
    'a new upload can follow a failed one, and the old error is cleared',
    () async {
      var fail = true;
      final h = _harness(
        (r) => fail ? const Reply(413) : const Reply(201, _receipt),
      );
      final vm = await start(h);
      await vm.submit(_file(), readOnly: false);
      expect(h.container.read(_provider).fileError, isNotNull);
      fail = false;
      await vm.submit(_file(), readOnly: false);
      final state = h.container.read(_provider);
      expect(state.fileError, isNull);
      expect(state.receipt, isNotNull);
    },
  );

  test('a success reloads the attempts list', () async {
    var listCalls = 0;
    final h = _harness((r) {
      if (r.method == 'POST') return const Reply(201, _receipt);
      if (r.path == '/api/student/submissions') {
        listCalls++;
        return const Reply(
          200,
          '{"items":[],"page":1,"pageSize":100,"totalCount":0,"totalPages":0}',
        );
      }
      return const Reply(404);
    });
    final attempts = assignmentAttemptsViewModelProvider('a1');
    final sub = h.container.listen(attempts, (_, _) {});
    addTearDown(sub.close);
    await h.container.read(attempts.future);
    expect(listCalls, 1);
    final vm = await start(h);
    await vm.submit(_file(), readOnly: false);
    await h.container.read(attempts.future);
    expect(listCalls, 2);
  });
}
