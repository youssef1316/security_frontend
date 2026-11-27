import 'dart:typed_data';

/// A file the user chose. The content is read when the upload starts, not
/// before.
final class UploadFile {
  const UploadFile({
    required this.name,
    required this.size,
    required this.readBytes,
  });

  final String name;
  final int size;
  final Future<Uint8List> Function() readBytes;
}
