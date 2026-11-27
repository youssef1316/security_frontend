import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:frontend/core/network/session_events.dart';
import 'package:mocktail/mocktail.dart';

class MockSessionEvents extends Mock implements SessionEvents {}

/// A request as the adapter saw it (headers copied at send time).
class Recorded {
  Recorded(this.method, this.path, this.headers, this.body, this.extra);

  final String method;
  final String path;
  final Map<String, Object?> headers;
  final String body;
  final Map<String, Object?> extra;

  String? header(String name) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == name.toLowerCase()) {
        return entry.value?.toString();
      }
    }
    return null;
  }
}

class Reply {
  const Reply(this.status, [this.body = '', this.headers = const {}]);

  final int status;
  final String body;
  final Map<String, List<String>> headers;
}

/// A fake network. [handler] decides the answer for each request.
class ScriptedAdapter implements HttpClientAdapter {
  ScriptedAdapter(this.handler);

  final FutureOr<Reply> Function(Recorded request) handler;
  final List<Recorded> requests = [];

  Iterable<Recorded> where(String method, String path) =>
      requests.where((r) => r.method == method && r.path == path);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    var body = '';
    if (requestStream != null) {
      final chunks = <int>[];
      await for (final chunk in requestStream) {
        chunks.addAll(chunk);
      }
      body = utf8.decode(chunks, allowMalformed: true);
    }
    final recorded = Recorded(
      options.method,
      options.uri.path,
      Map<String, Object?>.of(options.headers),
      body,
      Map<String, Object?>.of(options.extra),
    );
    requests.add(recorded);
    final reply = await handler(recorded);
    return ResponseBody.fromString(
      reply.body,
      reply.status,
      headers: {
        if (reply.body.isNotEmpty)
          Headers.contentTypeHeader: [Headers.jsonContentType],
        ...reply.headers,
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
