import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import 'error_text.dart';

/// UX-only upload checks, for early feedback. The server checks the size, the
/// extension and the content again and is the only authority.
///
/// Returns an error message, or null when the file looks acceptable.
/// [hasBytes] is true when the file content can be read (its size is known).
/// The extension is the text after the last dot, compared in lower case
/// against `AppConfig.allowedExtensions`; so `file.pdf.exe` and a name with no
/// extension are refused and `REPORT.PDF` is accepted.
String? checkPickedFile({
  required String name,
  required int size,
  required bool hasBytes,
}) {
  if (!hasBytes) return 'The file could not be read. Choose it again.';
  final dot = name.lastIndexOf('.');
  final extension = dot <= 0 ? '' : name.substring(dot).toLowerCase();
  if (!AppConfig.allowedExtensions.contains(extension)) {
    return 'This file type is not allowed. Allowed: $allowedExtensionsText.';
  }
  if (size > AppConfig.maxUploadBytes) {
    return 'The file is too large (maximum $maxUploadText).';
  }
  return null;
}

/// `.pdf, .docx, ...`
String get allowedExtensionsText => AppConfig.allowedExtensions.join(', ');

/// `25 MB`
String get maxUploadText => formatFileSize(AppConfig.maxUploadBytes);

/// `512 B`, `1.5 KB`, `25 MB`.
String formatFileSize(int bytes) {
  const kb = 1024;
  const mb = 1024 * 1024;
  String trim(double v) =>
      v.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');
  if (bytes >= mb) return '${trim(bytes / mb)} MB';
  if (bytes >= kb) return '${trim(bytes / kb)} KB';
  return '$bytes B';
}

/// A button that opens the browser file picker, shows the chosen file's name
/// and size, runs [checkPickedFile] and reports a good file through
/// [onChanged] (null when the choice is cleared or refused).
///
/// The caller reads the content with `PlatformFile.readAsBytes()` (or
/// `readAsByteStream()`) when it uploads.
class FilePickField extends StatefulWidget {
  const FilePickField({
    super.key,
    required this.onChanged,
    this.label = 'Choose file',
    this.enabled = true,
  });

  final ValueChanged<PlatformFile?> onChanged;
  final String label;
  final bool enabled;

  @override
  State<FilePickField> createState() => _FilePickFieldState();
}

class _FilePickFieldState extends State<FilePickField> {
  PlatformFile? _file;
  int? _size;
  String? _error;

  Future<void> _pick() async {
    PlatformFile? picked;
    int? size;
    try {
      picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: [
          for (final e in AppConfig.allowedExtensions) e.substring(1),
        ],
      );
      if (picked == null) return; // cancelled: keep the current choice
      size = await picked.length();
    } on Object {
      if (!mounted) return;
      setState(() {
        _file = null;
        _size = null;
        _error = 'The file could not be opened. Try again.';
      });
      widget.onChanged(null);
      return;
    }
    if (!mounted) return;
    final error = checkPickedFile(
      name: picked.name,
      size: size ?? 0,
      hasBytes: size != null,
    );
    setState(() {
      _file = error == null ? picked : null;
      _size = error == null ? size : null;
      _error = error;
    });
    widget.onChanged(error == null ? picked : null);
  }

  void _clear() {
    setState(() {
      _file = null;
      _size = null;
      _error = null;
    });
    widget.onChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    final file = _file;
    final size = _size;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: widget.enabled ? _pick : null,
            icon: const Icon(Icons.attach_file),
            label: Text(widget.label),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Allowed: $allowedExtensionsText. Maximum $maxUploadText.',
          style: textTheme.bodySmall,
        ),
        if (file != null && size != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: Text('${file.name} (${formatFileSize(size)})')),
              IconButton(
                tooltip: 'Remove file',
                icon: const Icon(Icons.close),
                onPressed: widget.enabled ? _clear : null,
              ),
            ],
          ),
        ],
        if (_error != null) ...[const SizedBox(height: 8), ErrorText(_error!)],
      ],
    );
  }
}
