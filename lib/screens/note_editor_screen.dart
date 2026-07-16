import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/note_model.dart';
import '../services/notes_provider.dart';
import '../services/auth_provider.dart';
import '../theme/app_theme.dart';
import 'drawing_screen.dart';
import 'attachments_screen.dart';

class NoteEditorScreen extends StatefulWidget {
  final NoteModel note;
  const NoteEditorScreen({super.key, required this.note});

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late TextEditingController _titleCtrl;
  late TextEditingController _contentCtrl;
  Timer? _saveTimer;
  bool _isSaving = false;
  bool _isDirty = false;
  DateTime? _lastSaved;
  final _contentFocus = FocusNode();
  late String _noteId;
  late NotesProvider _np;
  late AuthProvider _auth;

  @override
  void initState() {
    super.initState();
    _noteId = widget.note.id;
    _titleCtrl = TextEditingController(text: widget.note.title);
    _contentCtrl = TextEditingController(text: widget.note.content);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Cache provider references now. Calling context.read inside dispose()
    // is unsafe once the element has been deactivated and throws in debug
    // builds ("Looking up a deactivated widget's ancestor is unsafe").
    _np = context.read<NotesProvider>();
    _auth = context.read<AuthProvider>();
  }

  @override
  void didUpdateWidget(NoteEditorScreen old) {
    super.didUpdateWidget(old);
    if (old.note.id != widget.note.id) {
      // Save old note
      _saveTimer?.cancel();
      if (_isDirty) _saveNote();
      // Load new note
      _noteId = widget.note.id;
      _titleCtrl.text = widget.note.title;
      _contentCtrl.text = widget.note.content;
      _isDirty = false;
      _lastSaved = null;
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    if (_isDirty) {
      final note = _np.notes.where((n) => n.id == _noteId).firstOrNull;
      final key = _auth.encryptionKey;
      if (note != null && key != null) {
        _np.updateNote(
            note.copyWith(
                title: _titleCtrl.text, content: _contentCtrl.text),
            key);
      }
    }
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    _contentFocus.dispose();
    super.dispose();
  }

  void _onChanged() {
    setState(() => _isDirty = true);
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 600), _saveNote);
  }

  Future<void> _saveNote() async {
    if (!_isDirty) return;
    final note = _np.notes.where((n) => n.id == _noteId).firstOrNull;
    final key = _auth.encryptionKey;
    if (note == null || key == null) return;

    if (mounted) setState(() => _isSaving = true);
    await _np.updateNote(
        note.copyWith(title: _titleCtrl.text, content: _contentCtrl.text),
        key);
    if (mounted) {
      setState(() {
        _isSaving = false;
        _isDirty = false;
        _lastSaved = DateTime.now();
      });
    }
  }

  void _insertFormat(String prefix, [String? suffix]) {
    final ctrl = _contentCtrl;
    final text = ctrl.text;
    final sel = ctrl.selection;
    final start = sel.start < 0 ? text.length : sel.start;
    final end = sel.end < 0 ? text.length : sel.end;
    final selected = text.substring(start, end);
    final suf = suffix ?? prefix;
    final newText = text.substring(0, start) + prefix + selected + suf + text.substring(end);
    ctrl.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: start + prefix.length + selected.length + suf.length),
    );
    _onChanged();
  }

  void _insertLine(String prefix) {
    final ctrl = _contentCtrl;
    final text = ctrl.text;
    final pos = ctrl.selection.baseOffset < 0 ? text.length : ctrl.selection.baseOffset;
    // Find start of current line
    final lineStart = text.lastIndexOf('\n', pos - 1) + 1;
    final newText = text.substring(0, lineStart) + prefix + text.substring(lineStart);
    ctrl.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: pos + prefix.length),
    );
    _onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final np = context.watch<NotesProvider>();
    // Keep in sync if updated externally (e.g. drawing saved)
    final currentNote = np.notes.where((n) => n.id == _noteId).firstOrNull;

    return Column(
      children: [
        _buildToolbar(currentNote),
        // Title
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: TextField(
            controller: _titleCtrl,
            style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary),
            decoration: const InputDecoration(
              hintText: 'Note title',
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              isDense: true,
            ),
            onChanged: (_) => _onChanged(),
          ),
        ),
        const Divider(height: 16, indent: 16, endIndent: 16, color: AppColors.vaultBorder),
        // Content
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: TextField(
              controller: _contentCtrl,
              focusNode: _contentFocus,
              expands: true,
              maxLines: null,
              minLines: null,
              style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                  height: 1.6),
              decoration: const InputDecoration(
                hintText: 'Start writing...',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                isDense: true,
              ),
              onChanged: (_) => _onChanged(),
            ),
          ),
        ),
        // Bottom action bar
        _buildBottomBar(currentNote),
      ],
    );
  }

  Widget _buildToolbar(NoteModel? note) {
    final formats = [
      _FmtBtn(icon: Icons.format_bold, tooltip: 'Bold', onTap: () => _insertFormat('**')),
      _FmtBtn(icon: Icons.format_italic, tooltip: 'Italic', onTap: () => _insertFormat('*')),
      _FmtBtn(icon: Icons.title, tooltip: 'H1', onTap: () => _insertLine('# ')),
      _FmtBtn(icon: Icons.format_size, tooltip: 'H2', onTap: () => _insertLine('## ')),
      _FmtBtn(icon: Icons.format_list_bulleted, tooltip: 'Bullet List', onTap: () => _insertLine('- ')),
      _FmtBtn(icon: Icons.format_list_numbered, tooltip: 'Numbered List', onTap: () => _insertLine('1. ')),
      _FmtBtn(icon: Icons.link, tooltip: 'Link', onTap: () => _insertFormat('[', '](url)')),
      _FmtBtn(icon: Icons.code, tooltip: 'Code', onTap: () => _insertFormat('`')),
    ];

    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: const BoxDecoration(
        color: AppColors.vaultSurface,
        border: Border(
          bottom: BorderSide(color: AppColors.vaultBorder),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: formats
                    .map((f) => IconButton(
                          icon: Icon(f.icon, size: 18),
                          tooltip: f.tooltip,
                          onPressed: f.onTap,
                          color: AppColors.textSecondary,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          constraints: const BoxConstraints(),
                        ))
                    .toList(),
              ),
            ),
          ),
          // Save status
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _isSaving
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: AppColors.accentPrimary))
                : _isDirty
                    ? const Icon(Icons.circle, size: 8, color: AppColors.statusWarning)
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.check_circle_outline,
                              size: 14, color: AppColors.statusSuccess),
                          const SizedBox(width: 4),
                          const Icon(Icons.lock, size: 12, color: AppColors.accentPrimary),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(NoteModel? note) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        color: AppColors.vaultSurface,
        border: Border(top: BorderSide(color: AppColors.vaultBorder)),
      ),
      child: Row(
        children: [
          _BottomAction(
            icon: Icons.brush_outlined,
            label: 'Canvas',
            hasData: note?.drawing != null,
            onTap: () {
              if (note == null) return;
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DrawingScreen(
                    note: note,
                    initialData: note.drawing,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          _BottomAction(
            icon: Icons.attach_file,
            label:
                'Files (${note?.attachmentIds.length ?? 0})',
            onTap: () {
              if (note == null) return;
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AttachmentsScreen(note: note),
                ),
              );
            },
          ),
          const Spacer(),
          if (_lastSaved != null)
            Text(
              _formatSaveTime(_lastSaved!),
              style: const TextStyle(
                  fontSize: 11, color: AppColors.textTertiary),
            ),
        ],
      ),
    );
  }

  String _formatSaveTime(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inSeconds < 60) return 'Saved just now';
    if (diff.inMinutes < 60) return 'Saved ${diff.inMinutes}m ago';
    return 'Saved ${diff.inHours}h ago';
  }
}

class _FmtBtn {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  const _FmtBtn({required this.icon, required this.tooltip, required this.onTap});
}

class _BottomAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool hasData;

  const _BottomAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.hasData = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.vaultElevated,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: hasData ? AppColors.accentPrimary.withValues(alpha: 0.4) : AppColors.vaultBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 14,
                color: hasData ? AppColors.accentPrimary : AppColors.textSecondary),
            const SizedBox(width: 5),
            Text(label,
                style: TextStyle(
                    fontSize: 12,
                    color: hasData ? AppColors.accentPrimary : AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
