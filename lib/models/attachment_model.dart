import 'dart:typed_data';

class AttachmentModel {
  final String id;
  final String noteId;
  final String filename;
  final String mimeType;
  final Uint8List data;
  final int size;
  final int createdAt;

  AttachmentModel({
    required this.id,
    required this.noteId,
    required this.filename,
    required this.mimeType,
    required this.data,
    required this.size,
    required this.createdAt,
  });

  bool get isImage => mimeType.startsWith('image/');
  bool get isPdf => mimeType.contains('pdf');
  bool get isText => mimeType.contains('text') || mimeType.contains('document');

  String get formattedSize {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
