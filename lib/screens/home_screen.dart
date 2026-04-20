import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_provider.dart';
import '../services/notes_provider.dart';
import '../models/note_model.dart';
import '../theme/app_theme.dart';
import 'note_editor_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _showSearch = false;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadNotes());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadNotes() async {
    final auth = context.read<AuthProvider>();
    final notes = context.read<NotesProvider>();
    if (auth.encryptionKey != null) {
      await notes.loadNotes(auth.encryptionKey!);
    }
  }

  Future<void> _createNote(String? parentId) async {
    final auth = context.read<AuthProvider>();
    final notes = context.read<NotesProvider>();
    final key = auth.encryptionKey;
    if (key == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not authenticated — please unlock first')),
      );
      return;
    }
    final note = await notes.createNote(parentId, 'note', key);
    if (mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => _NoteEditorPage(noteId: note.id)),
      );
    }
  }

  Future<void> _createFolder(String? parentId) async {
    final auth = context.read<AuthProvider>();
    final notes = context.read<NotesProvider>();
    if (auth.encryptionKey == null) return;
    await notes.createNote(parentId, 'folder', auth.encryptionKey!);
  }

  void _openNote(String noteId) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _NoteEditorPage(noteId: noteId)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.vaultBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            if (_showSearch) _buildSearchBar(),
            Expanded(child: _buildNotesList()),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createNote(null),
        backgroundColor: AppColors.accentPrimary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('New Note',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: AppColors.vaultSurface,
        border: Border(bottom: BorderSide(color: AppColors.vaultBorder)),
      ),
      child: Row(
        children: [
          const Icon(Icons.shield_outlined,
              size: 22, color: AppColors.accentPrimary),
          const SizedBox(width: 10),
          const Text('SecureNotes',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          const Spacer(),
          // New folder button
          IconButton(
            icon: const Icon(Icons.create_new_folder_outlined,
                color: AppColors.textSecondary, size: 22),
            tooltip: 'New Folder',
            onPressed: () => _createFolder(null),
          ),
          IconButton(
            icon: Icon(_showSearch ? Icons.search_off : Icons.search,
                color: AppColors.textSecondary, size: 22),
            onPressed: () {
              setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch) {
                  _searchCtrl.clear();
                  context.read<NotesProvider>().setSearchQuery('');
                }
              });
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert,
                color: AppColors.textSecondary, size: 22),
            color: AppColors.vaultSurface,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppColors.vaultBorder)),
            onSelected: (val) {
              if (val == 'lock') context.read<AuthProvider>().lock();
              if (val == 'settings') {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const SettingsScreen()));
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'lock',
                child: Row(children: [
                  Icon(Icons.lock_outline,
                      size: 18, color: AppColors.textSecondary),
                  SizedBox(width: 10),
                  Text('Lock App',
                      style: TextStyle(color: AppColors.textPrimary)),
                ]),
              ),
              const PopupMenuItem(
                value: 'settings',
                child: Row(children: [
                  Icon(Icons.settings_outlined,
                      size: 18, color: AppColors.textSecondary),
                  SizedBox(width: 10),
                  Text('Settings',
                      style: TextStyle(color: AppColors.textPrimary)),
                ]),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      color: AppColors.vaultSurface,
      child: TextField(
        controller: _searchCtrl,
        autofocus: true,
        style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
        onChanged: (q) => context.read<NotesProvider>().setSearchQuery(q),
        decoration: InputDecoration(
          hintText: 'Search notes...',
          prefixIcon: const Icon(Icons.search,
              color: AppColors.textTertiary, size: 20),
          suffixIcon: _searchCtrl.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear,
                      color: AppColors.textTertiary, size: 18),
                  onPressed: () {
                    _searchCtrl.clear();
                    context.read<NotesProvider>().setSearchQuery('');
                    setState(() {});
                  })
              : null,
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.vaultBorder)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.vaultBorder)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: AppColors.accentPrimary, width: 1.5)),
          filled: true,
          fillColor: AppColors.vaultElevated,
        ),
      ),
    );
  }

  Widget _buildNotesList() {
    return Consumer<NotesProvider>(builder: (ctx, np, _) {
      if (np.isLoading) {
        return const Center(
            child: CircularProgressIndicator(color: AppColors.accentPrimary));
      }

      // Search results mode
      if (np.searchQuery.isNotEmpty) {
        final results = np.searchResults;
        if (results.isEmpty) {
          return _buildEmptySearch(np.searchQuery);
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          itemCount: results.length,
          itemBuilder: (_, i) => _NoteCard(
            note: results[i],
            depth: 0,
            onTap: () => _openNote(results[i].id),
            onCreateNote: _createNote,
            onCreateFolder: _createFolder,
          ),
        );
      }

      // Normal tree mode
      final root = np.getRootNotes();
      if (root.isEmpty) {
        return _buildEmptyState();
      }

      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: root
            .map((n) => _NoteTreeItem(
                  note: n,
                  depth: 0,
                  onOpenNote: _openNote,
                  onCreateNote: _createNote,
                  onCreateFolder: _createFolder,
                ))
            .toList(),
      );
    });
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppColors.accentPrimary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: AppColors.accentPrimary.withValues(alpha: 0.2)),
              ),
              child: const Icon(Icons.lock_outlined,
                  size: 44, color: AppColors.accentPrimary),
            ),
            const SizedBox(height: 24),
            const Text('Your vault is empty',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 10),
            const Text(
                'Create your first note. Everything is encrypted\nand stored only on this device.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    height: 1.5)),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _createNote(null),
                icon: const Icon(Icons.add, size: 20),
                label: const Text('Create First Note',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptySearch(String query) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.search_off, size: 56, color: AppColors.textTertiary),
          const SizedBox(height: 16),
          Text('No results for "$query"',
              style: const TextStyle(
                  fontSize: 16, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Tree item — renders folder or note card
// ─────────────────────────────────────────────
class _NoteTreeItem extends StatelessWidget {
  final NoteModel note;
  final int depth;
  final void Function(String) onOpenNote;
  final Future<void> Function(String?) onCreateNote;
  final Future<void> Function(String?) onCreateFolder;

  const _NoteTreeItem({
    required this.note,
    required this.depth,
    required this.onOpenNote,
    required this.onCreateNote,
    required this.onCreateFolder,
  });

  @override
  Widget build(BuildContext context) {
    final np = context.watch<NotesProvider>();
    final auth = context.read<AuthProvider>();
    final children = np.getChildren(note.id);

    if (note.isFolder) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Folder row
          InkWell(
            onTap: () {
              if (auth.encryptionKey != null) {
                np.toggleExpand(note.id, auth.encryptionKey!);
              }
            },
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: EdgeInsets.only(
                  left: depth * 16.0, top: 6, bottom: 6, right: 4),
              child: Row(
                children: [
                  Icon(
                    note.isExpanded
                        ? Icons.folder_open_rounded
                        : Icons.folder_rounded,
                    size: 20,
                    color: AppColors.statusWarning,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(note.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary)),
                  ),
                  // Add note inside folder
                  _SmallIconBtn(
                    icon: Icons.note_add_outlined,
                    onTap: () => onCreateNote(note.id),
                  ),
                  _SmallIconBtn(
                    icon: note.isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    onTap: () {
                      if (auth.encryptionKey != null) {
                        np.toggleExpand(note.id, auth.encryptionKey!);
                      }
                    },
                  ),
                  _DeleteBtn(note: note),
                ],
              ),
            ),
          ),
          // Children
          if (note.isExpanded)
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Column(
                children: children
                    .map((child) => _NoteTreeItem(
                          note: child,
                          depth: depth + 1,
                          onOpenNote: onOpenNote,
                          onCreateNote: onCreateNote,
                          onCreateFolder: onCreateFolder,
                        ))
                    .toList(),
              ),
            ),
          if (note.isExpanded && children.isEmpty)
            Padding(
              padding: EdgeInsets.only(left: depth * 16.0 + 32, bottom: 4),
              child: TextButton.icon(
                onPressed: () => onCreateNote(note.id),
                icon: const Icon(Icons.add, size: 14),
                label: const Text('Add note', style: TextStyle(fontSize: 12)),
                style: TextButton.styleFrom(
                    foregroundColor: AppColors.textTertiary,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4)),
              ),
            ),
          const SizedBox(height: 4),
        ],
      );
    }

    // Note card
    return _NoteCard(
      note: note,
      depth: depth,
      onTap: () => onOpenNote(note.id),
      onCreateNote: onCreateNote,
      onCreateFolder: onCreateFolder,
    );
  }
}

// ─────────────────────────────────────────────
// Note card
// ─────────────────────────────────────────────
class _NoteCard extends StatelessWidget {
  final NoteModel note;
  final int depth;
  final VoidCallback onTap;
  final Future<void> Function(String?) onCreateNote;
  final Future<void> Function(String?) onCreateFolder;

  const _NoteCard({
    required this.note,
    required this.depth,
    required this.onTap,
    required this.onCreateNote,
    required this.onCreateFolder,
  });

  @override
  Widget build(BuildContext context) {
    final preview = note.content.trim().isEmpty
        ? 'No content'
        : note.content.trim().replaceAll('\n', ' ');

    final updatedAt = DateTime.fromMillisecondsSinceEpoch(note.updatedAt);
    final timeStr = _formatDate(updatedAt);

    return Padding(
      padding: EdgeInsets.only(left: depth * 16.0, bottom: 8),
      child: GestureDetector(
        onLongPress: () => _showContextMenu(context),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.vaultSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.vaultBorder),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        note.title.isEmpty ? 'Untitled' : note.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.chevron_right,
                        size: 18, color: AppColors.textTertiary),
                  ],
                ),
                if (note.content.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    preview,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        height: 1.4),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(timeStr,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textTertiary)),
                    const Spacer(),
                    if (note.drawing != null)
                      _Badge(icon: Icons.brush_outlined, label: 'Drawing'),
                    if (note.attachmentIds.isNotEmpty) ...[
                      if (note.drawing != null) const SizedBox(width: 6),
                      _Badge(
                          icon: Icons.attach_file,
                          label: '${note.attachmentIds.length}'),
                    ],
                    // Lock badge
                    const SizedBox(width: 6),
                    const Icon(Icons.lock_outline,
                        size: 12, color: AppColors.accentPrimary),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  void _showContextMenu(BuildContext context) {
    final np = context.read<NotesProvider>();
    final auth = context.read<AuthProvider>();

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.vaultSurface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: AppColors.vaultBorder,
                  borderRadius: BorderRadius.circular(2)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Text(note.title.isEmpty ? 'Untitled' : note.title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                      color: AppColors.textPrimary)),
            ),
            const Divider(height: 1, color: AppColors.vaultBorder),
            ListTile(
              leading:
                  const Icon(Icons.edit_outlined, color: AppColors.textSecondary),
              title: const Text('Open',
                  style: TextStyle(color: AppColors.textPrimary)),
              onTap: () {
                Navigator.pop(context);
                onTap();
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline,
                  color: AppColors.statusDanger),
              title: const Text('Delete',
                  style: TextStyle(color: AppColors.statusDanger)),
              onTap: () async {
                Navigator.pop(context);
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    backgroundColor: AppColors.vaultSurface,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    title: const Text('Delete Note?',
                        style: TextStyle(color: AppColors.textPrimary)),
                    content: Text(
                        'Delete "${note.title.isEmpty ? 'Untitled' : note.title}"? This cannot be undone.',
                        style:
                            const TextStyle(color: AppColors.textSecondary)),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel',
                              style:
                                  TextStyle(color: AppColors.textSecondary))),
                      TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Delete',
                              style:
                                  TextStyle(color: AppColors.statusDanger))),
                    ],
                  ),
                );
                if (confirm == true && auth.encryptionKey != null) {
                  await np.deleteNote(note.id, auth.encryptionKey!);
                }
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Full-screen note editor page
// ─────────────────────────────────────────────
class _NoteEditorPage extends StatelessWidget {
  final String noteId;
  const _NoteEditorPage({required this.noteId});

  @override
  Widget build(BuildContext context) {
    return Consumer<NotesProvider>(builder: (ctx, np, _) {
      final note = np.notes.where((n) => n.id == noteId).firstOrNull;
      if (note == null) {
        return const Scaffold(
          backgroundColor: AppColors.vaultBg,
          body: Center(
              child: Text('Note not found',
                  style: TextStyle(color: AppColors.textSecondary))),
        );
      }
      return Scaffold(
        backgroundColor: AppColors.vaultBg,
        body: SafeArea(
          child: Column(
            children: [
              // Back header
              Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: const BoxDecoration(
                  color: AppColors.vaultSurface,
                  border:
                      Border(bottom: BorderSide(color: AppColors.vaultBorder)),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new,
                          color: AppColors.textSecondary, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Text(
                        note.title.isEmpty ? 'New Note' : note.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: NoteEditorScreen(note: note)),
            ],
          ),
        ),
      );
    });
  }
}

// ─────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────
class _SmallIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _SmallIconBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 18, color: AppColors.textTertiary),
        ),
      );
}

class _DeleteBtn extends StatelessWidget {
  final NoteModel note;
  const _DeleteBtn({required this.note});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final np = context.read<NotesProvider>();
        final auth = context.read<AuthProvider>();
        final confirm = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: AppColors.vaultSurface,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Delete Folder?',
                style: TextStyle(color: AppColors.textPrimary)),
            content: const Text(
                'This will delete the folder and all its contents.',
                style: TextStyle(color: AppColors.textSecondary)),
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
        if (confirm == true && auth.encryptionKey != null) {
          await np.deleteNote(note.id, auth.encryptionKey!);
        }
      },
      borderRadius: BorderRadius.circular(6),
      child: const Padding(
        padding: EdgeInsets.all(6),
        child: Icon(Icons.delete_outline,
            size: 17, color: AppColors.statusDanger),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Badge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: AppColors.vaultElevated,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.vaultBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 10, color: AppColors.textTertiary),
            const SizedBox(width: 3),
            Text(label,
                style: const TextStyle(
                    fontSize: 10, color: AppColors.textTertiary)),
          ],
        ),
      );
}
