import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/note_model.dart';
import '../models/attachment_model.dart';
import '../services/storage_service.dart';

class NotesProvider extends ChangeNotifier {
  List<NoteModel> _notes = [];
  String? _selectedNoteId;
  bool _isLoading = false;
  String _searchQuery = '';
  List<NoteModel> _searchResults = [];

  List<NoteModel> get notes => _notes;
  String? get selectedNoteId => _selectedNoteId;
  NoteModel? get selectedNote =>
      _notes.where((n) => n.id == _selectedNoteId).firstOrNull;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  List<NoteModel> get searchResults => _searchResults;

  Future<void> loadNotes(Uint8List key) async {
    _isLoading = true;
    notifyListeners();
    try {
      _notes = await StorageService.getAllNotes(key);
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  void clear() {
    _notes = [];
    _selectedNoteId = null;
    _searchQuery = '';
    _searchResults = [];
    notifyListeners();
  }

  Future<NoteModel> createNote(
      String? parentId, String type, Uint8List key) async {
    const uuid = Uuid();
    final now = DateTime.now().millisecondsSinceEpoch;
    final note = NoteModel(
      id: uuid.v4(),
      parentId: parentId,
      type: type,
      title: type == 'folder' ? 'New Folder' : 'New Note',
      content: '',
      order: _notes.length,
      createdAt: now,
      updatedAt: now,
      isExpanded: false,
      attachmentIds: [],
      drawing: null,
    );
    await StorageService.saveNote(note, key);
    _notes = [..._notes, note];
    _selectedNoteId = note.isNote ? note.id : _selectedNoteId;
    notifyListeners();
    return note;
  }

  Future<void> updateNote(NoteModel note, Uint8List key) async {
    final updated = note.copyWith(
        updatedAt: DateTime.now().millisecondsSinceEpoch);
    await StorageService.saveNote(updated, key);
    _notes = _notes.map((n) => n.id == note.id ? updated : n).toList();
    notifyListeners();
  }

  Future<void> deleteNote(String id, Uint8List key) async {
    // Collect all IDs to delete (note + descendants)
    final toDelete = _collectDescendants(id);
    toDelete.add(id);
    for (final noteId in toDelete) {
      await StorageService.deleteNote(noteId);
      await StorageService.deleteAttachmentsByNoteId(noteId);
    }
    _notes = _notes.where((n) => !toDelete.contains(n.id)).toList();
    if (toDelete.contains(_selectedNoteId)) _selectedNoteId = null;
    notifyListeners();
  }

  List<String> _collectDescendants(String parentId) {
    final result = <String>[];
    for (final n in _notes.where((n) => n.parentId == parentId)) {
      result.add(n.id);
      result.addAll(_collectDescendants(n.id));
    }
    return result;
  }

  void selectNote(String? id) {
    _selectedNoteId = id;
    notifyListeners();
  }

  Future<void> toggleExpand(String id, Uint8List key) async {
    final note = _notes.where((n) => n.id == id).firstOrNull;
    if (note == null || !note.isFolder) return;
    final updated = note.copyWith(isExpanded: !note.isExpanded);
    await StorageService.saveNote(updated, key);
    _notes = _notes.map((n) => n.id == id ? updated : n).toList();
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    if (query.trim().isEmpty) {
      _searchResults = [];
    } else {
      _searchResults = _notes
          .where((n) =>
              n.isNote &&
              (n.title.toLowerCase().contains(query.toLowerCase()) ||
                  n.content.toLowerCase().contains(query.toLowerCase())))
          .toList();
    }
    notifyListeners();
  }

  // ===================== Attachments =====================

  Future<List<AttachmentModel>> getAttachments(
      String noteId, Uint8List key) async {
    return StorageService.getAttachmentsByNoteId(noteId, key);
  }

  Future<void> saveAttachment(
      AttachmentModel attachment, NoteModel note, Uint8List key) async {
    await StorageService.saveAttachment(attachment, key);
    final updated = note.copyWith(
      attachmentIds: [...note.attachmentIds, attachment.id],
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    await StorageService.saveNote(updated, key);
    _notes = _notes.map((n) => n.id == note.id ? updated : n).toList();
    notifyListeners();
  }

  Future<void> deleteAttachment(
      String attachmentId, NoteModel note, Uint8List key) async {
    await StorageService.deleteAttachment(attachmentId);
    final updated = note.copyWith(
      attachmentIds:
          note.attachmentIds.where((id) => id != attachmentId).toList(),
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    await StorageService.saveNote(updated, key);
    _notes = _notes.map((n) => n.id == note.id ? updated : n).toList();
    notifyListeners();
  }

  List<NoteModel> getRootNotes() =>
      _notes.where((n) => n.parentId == null).toList()
        ..sort((a, b) => a.order.compareTo(b.order));

  List<NoteModel> getChildren(String parentId) =>
      _notes.where((n) => n.parentId == parentId).toList()
        ..sort((a, b) => a.order.compareTo(b.order));
}
