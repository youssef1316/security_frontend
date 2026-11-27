import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../courses_providers.dart';
import '../../courses_strings.dart';

/// A Download button. The file is never shown in the page: the browser
/// downloads it from the API path (APP_FLOW 10.2). The downloader comes from
/// `fileDownloaderProvider`, so a test can check the path.
///
/// [pathBuilder] runs on press, because building a path with a bad id throws
/// an `ArgumentError`.
class FileDownloadButton extends ConsumerWidget {
  const FileDownloadButton({
    super.key,
    required this.pathBuilder,
    required this.fileLabel,
  });

  final String Function() pathBuilder;

  /// Names the file for screen readers (the tooltip). Shown as text only.
  final String fileLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Tooltip(
      message: '${CoursesStrings.download} $fileLabel',
      child: TextButton.icon(
        icon: const Icon(Icons.download),
        label: const Text(CoursesStrings.download),
        onPressed: () {
          try {
            ref.read(fileDownloaderProvider)(pathBuilder());
          } on ArgumentError {
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              const SnackBar(content: Text(CoursesStrings.downloadFailed)),
            );
          }
        },
      ),
    );
  }
}
