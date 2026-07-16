import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../models/note_model.dart';
import '../models/attachment_model.dart';
import '../services/notes_provider.dart';
import '../services/auth_provider.dart';
import '../theme/app_theme.dart';
import 'package:uuid/uuid.dart';

class AttachmentsScreen extends StatefulWidget {
  final NoteModel note;
  const AttachmentsScreen({super.key, required this.note});

  @override
  State<AttachmentsScreen> createState() => _AttachmentsScreenState();
}

class _AttachmentsScreenState extends State<AttachmentsScreen> {
  List<AttachmentModel> _attachments = [];
  bool _isLoading = true;


  @override
  void initState() {
    super.initState();
    _loadAttachments();
  }

  Future<void> _loadAttachments() async {
    final key = context.read<AuthProvider>().encryptionKey;
    if (key == null) {
      // Don't spin forever if the vault is locked/unavailable.
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    final list = await context
        .read<NotesProvider>()
        .getAttachments(widget.note.id, key);
    if (mounted) {
      setState(() {
        _attachments = list;
        _isLoading = false;
      });
    }
  }

  void _previewAttachment(AttachmentModel att) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogCtx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                maxScale: 5,
                child: Center(
                  child: Image.memory(att.data, gaplessPlayback: true),
                ),
              ),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(dialogCtx),
              ),
            ),
            Positioned(
              left: 8,
              bottom: 8,
              child: Text(att.filename,
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addFiles() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withData: true,
      type: FileType.custom,
      allowedExtensions: [
        'jpg', 'jpeg', 'png', 'gif', 'webp', 'pdf', 'txt', 'md',
        'doc', 'docx', 'zip', 'mp3', 'mp4', 'json', 'csv'
      ],
    );
    if (result == null || result.files.isEmpty) return;

    if (!mounted) return;
    final np = context.read<NotesProvider>();
    final auth = context.read<AuthProvider>();
    final encKey = auth.encryptionKey;
    if (encKey == null) return;

    const uuid = Uuid();
    final currentNote = np.notes.where((n) => n.id == widget.note.id).firstOrNull
        ?? widget.note;

    for (final file in result.files) {
      if (file.bytes == null) continue;
      if (file.size > 10 * 1024 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('${file.name} exceeds 10MB limit'),
            backgroundColor: AppColors.statusWarning,
          ));
        }
        continue;
      }

      final attachment = AttachmentModel(
        id: uuid.v4(),
        noteId: widget.note.id,
        filename: file.name,
        mimeType: _mimeFromExtension(file.extension ?? ''),
        data: file.bytes!,
        size: file.size,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );

      await np.saveAttachment(attachment, currentNote, encKey);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Files added successfully'),
        backgroundColor: AppColors.statusSuccess,
        duration: Duration(seconds: 1),
      ));
      await _loadAttachments();
    }
  }

  Future<void> _deleteAttachment(AttachmentModel attachment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.vaultSurface,
        title: const Text('Delete Attachment?',
            style: TextStyle(color: AppColors.textPrimary)),
        content: Text('Delete "${attachment.filename}"?',
            style: const TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel',
                  style: TextStyle(color: AppColors.textSecondary))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete',
                  style: TextStyle(color: AppColors.statusDanger))),
        ],
      ),
    );
    if (confirmed != true) return;

    if (!mounted) return;
    final np = context.read<NotesProvider>();
    final auth = context.read<AuthProvider>();
    final encKey = auth.encryptionKey;
    if (encKey == null) return;

    final currentNote = np.notes.where((n) => n.id == widget.note.id).firstOrNull
        ?? widget.note;
    await np.deleteAttachment(attachment.id, currentNote, encKey);
    await _loadAttachments();
  }

  String _mimeFromExtension(String ext) {
    switch (ext.toLowerCase()) {
      case 'jpg': case 'jpeg': return 'image/jpeg';
      case 'png': return 'image/png';
      case 'gif': return 'image/gif';
      case 'webp': return 'image/webp';
      case 'pdf': return 'application/pdf';
      case 'txt': case 'md': return 'text/plain';
      case 'doc': return 'application/msword';
      case 'docx': return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'json': return 'application/json';
      case 'csv': return 'text/csv';
      case 'mp3': return 'audio/mpeg';
      case 'mp4': return 'video/mp4';
      case 'zip': return 'application/zip';
      default: return 'application/octet-stream';
    }
  }

  IconData _iconForMime(String mime) {
    if (mime.startsWith('image/')) return Icons.image_outlined;
    if (mime.contains('pdf')) return Icons.picture_as_pdf_outlined;
    if (mime.contains('text') || mime.contains('document')) return Icons.description_outlined;
    if (mime.contains('audio')) return Icons.audio_file_outlined;
    if (mime.contains('video')) return Icons.video_file_outlined;
    if (mime.contains('json') || mime.contains('code')) return Icons.code_outlined;
    if (mime.contains('zip')) return Icons.folder_zip_outlined;
    return Icons.attach_file;
  }

  Color _colorForMime(String mime) {
    if (mime.startsWith('image/')) return AppColors.statusSuccess;
    if (mime.contains('pdf')) return AppColors.statusDanger;
    if (mime.contains('text') || mime.contains('document')) return AppColors.statusInfo;
    if (mime.contains('audio') || mime.contains('video')) return const Color(0xFF8B5CF6);
    return AppColors.accentPrimary;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.vaultBg,
      appBar: AppBar(
        backgroundColor: AppColors.vaultSurface,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textSecondary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Attachments',
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600)),
            Text('${_attachments.length} file${_attachments.length == 1 ? '' : 's'}',
                style: const TextStyle(
                    color: AppColors.textTertiary, fontSize: 12)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ElevatedButton.icon(
              onPressed: _addFiles,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add'),
              style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  textStyle: const TextStyle(fontSize: 13)),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.accentPrimary))
          : _attachments.isEmpty
              ? _buildEmpty()
              : _buildList(),
      // Preview modal
      floatingActionButton: null,
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.vaultSurface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.vaultBorder),
            ),
            child: const Icon(Icons.attach_file,
                size: 40, color: AppColors.textTertiary),
          ),
          const SizedBox(height: 16),
          const Text('No attachments yet',
              style: TextStyle(
                  color: AppColors.textSecondary, fontSize: 16)),
          const SizedBox(height: 8),
          const Text('Add images, PDFs, or documents',
              style: TextStyle(color: AppColors.textTertiary, fontSize: 13)),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _addFiles,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Attachment'),
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _attachments.length,
      itemBuilder: (_, i) {
        final att = _attachments[i];
        final color = _colorForMime(att.mimeType);
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.vaultSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.vaultBorder),
          ),
          child: Row(
            children: [
              // Icon / thumbnail
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: att.isImage
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(att.data, fit: BoxFit.cover))
                    : Icon(_iconForMime(att.mimeType), color: color, size: 24),
              ),
              const SizedBox(width: 12),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(att.filename,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500)),
                    const SizedBox(height: 2),
                    Text(att.formattedSize,
                        style: const TextStyle(
                            color: AppColors.textTertiary, fontSize: 11)),
                  ],
                ),
              ),
              // Actions
              if (att.isImage)
                IconButton(
                  icon: const Icon(Icons.visibility_outlined,
                      color: AppColors.textSecondary, size: 18),
                  onPressed: () => _previewAttachment(att),
                ),
              IconButton(
                icon: const Icon(Icons.delete_outline,
                    color: AppColors.statusDanger, size: 18),
                onPressed: () => _deleteAttachment(att),
              ),
            ],
          ),
        );
      },
    );
  }
}
