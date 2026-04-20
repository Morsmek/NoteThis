import 'dart:convert';
import 'dart:typed_data';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/note_model.dart';
import '../models/attachment_model.dart';
import '../models/app_state_model.dart';
import 'encryption_service.dart';

class StorageService {
  static const String _notesBox = 'notes';
  static const String _attachmentsBox = 'attachments';
  static const String _appStateBox = 'appState';
  static const String _appStateKey = 'state';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(_notesBox);
    await Hive.openBox(_attachmentsBox);
    await Hive.openBox(_appStateBox);
  }

  // =================== App State ===================

  static Future<bool> isInitialized() async {
    final box = Hive.box(_appStateBox);
    return box.containsKey(_appStateKey);
  }

  static Future<void> saveAppState({
    required Uint8List salt,
    required String encryptedKey,
    required int autoLockMinutes,
  }) async {
    final box = Hive.box(_appStateBox);
    await box.put(_appStateKey, {
      'salt': base64.encode(salt),
      'encryptedKey': encryptedKey,
      'autoLockMinutes': autoLockMinutes,
      'lastActivity': DateTime.now().millisecondsSinceEpoch,
    });
  }

  static Future<AppStateModel?> getAppState() async {
    final box = Hive.box(_appStateBox);
    final data = box.get(_appStateKey);
    if (data == null) return null;
    return AppStateModel(
      salt: base64.decode(data['salt'] as String),
      encryptedKey: data['encryptedKey'] as String,
      autoLockMinutes: data['autoLockMinutes'] as int? ?? 5,
      lastActivity: data['lastActivity'] as int? ?? 0,
    );
  }

  static Future<void> clearAllData() async {
    await Hive.box(_notesBox).clear();
    await Hive.box(_attachmentsBox).clear();
    await Hive.box(_appStateBox).clear();
  }

  // =================== Notes ===================

  static Future<List<NoteModel>> getAllNotes(Uint8List key) async {
    final box = Hive.box(_notesBox);
    final notes = <NoteModel>[];
    for (final k in box.keys) {
      try {
        final raw = box.get(k) as Map?;
        if (raw == null) continue;
        final note = _decryptNote(raw, key);
        if (note != null) notes.add(note);
      } catch (_) {}
    }
    notes.sort((a, b) => a.order.compareTo(b.order));
    return notes;
  }

  static Future<void> saveNote(NoteModel note, Uint8List key) async {
    final box = Hive.box(_notesBox);
    await box.put(note.id, _encryptNote(note, key));
  }

  static Future<void> deleteNote(String id) async {
    final box = Hive.box(_notesBox);
    await box.delete(id);
  }

  static Map<String, dynamic> _encryptNote(NoteModel note, Uint8List key) {
    return {
      'id': note.id,
      'parentId': note.parentId,
      'type': note.type,
      'encTitle': EncryptionService.encryptString(note.title, key),
      'encContent': EncryptionService.encryptString(note.content, key),
      'order': note.order,
      'createdAt': note.createdAt,
      'updatedAt': note.updatedAt,
      'isExpanded': note.isExpanded,
      'attachmentIds': note.attachmentIds,
      'encDrawing': note.drawing != null
          ? EncryptionService.encryptString(note.drawing!, key)
          : null,
    };
  }

  static NoteModel? _decryptNote(Map raw, Uint8List key) {
    try {
      final title = EncryptionService.decryptString(
              raw['encTitle'] as String, key) ??
          'Untitled';
      final content = EncryptionService.decryptString(
              raw['encContent'] as String, key) ??
          '';
      String? drawing;
      if (raw['encDrawing'] != null) {
        drawing = EncryptionService.decryptString(
            raw['encDrawing'] as String, key);
      }
      return NoteModel(
        id: raw['id'] as String,
        parentId: raw['parentId'] as String?,
        type: raw['type'] as String,
        title: title,
        content: content,
        order: raw['order'] as int? ?? 0,
        createdAt: raw['createdAt'] as int? ?? 0,
        updatedAt: raw['updatedAt'] as int? ?? 0,
        isExpanded: raw['isExpanded'] as bool? ?? false,
        attachmentIds: List<String>.from(raw['attachmentIds'] as List? ?? []),
        drawing: drawing,
      );
    } catch (_) {
      return null;
    }
  }

  // =================== Attachments ===================

  static Future<void> saveAttachment(
      AttachmentModel attachment, Uint8List key) async {
    final box = Hive.box(_attachmentsBox);
    final encData = EncryptionService.encryptBinary(attachment.data, key);
    final encFilename =
        EncryptionService.encryptString(attachment.filename, key);
    await box.put(attachment.id, {
      'id': attachment.id,
      'noteId': attachment.noteId,
      'encFilename': encFilename,
      'mimeType': attachment.mimeType,
      'encData': encData,
      'size': attachment.size,
      'createdAt': attachment.createdAt,
    });
  }

  static Future<List<AttachmentModel>> getAttachmentsByNoteId(
      String noteId, Uint8List key) async {
    final box = Hive.box(_attachmentsBox);
    final result = <AttachmentModel>[];
    for (final k in box.keys) {
      try {
        final raw = box.get(k) as Map?;
        if (raw == null) continue;
        if (raw['noteId'] != noteId) continue;
        final filename = EncryptionService.decryptString(
                raw['encFilename'] as String, key) ??
            'unknown';
        final encData = raw['encData'];
        Uint8List? data;
        if (encData is Uint8List) {
          data = EncryptionService.decryptBinary(encData, key);
        } else if (encData is List) {
          data = EncryptionService.decryptBinary(
              Uint8List.fromList(encData.cast<int>()), key);
        }
        if (data == null) continue;
        result.add(AttachmentModel(
          id: raw['id'] as String,
          noteId: raw['noteId'] as String,
          filename: filename,
          mimeType: raw['mimeType'] as String? ?? '',
          data: data,
          size: raw['size'] as int? ?? 0,
          createdAt: raw['createdAt'] as int? ?? 0,
        ));
      } catch (_) {}
    }
    result.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return result;
  }

  static Future<void> deleteAttachment(String id) async {
    final box = Hive.box(_attachmentsBox);
    await box.delete(id);
  }

  static Future<void> deleteAttachmentsByNoteId(String noteId) async {
    final box = Hive.box(_attachmentsBox);
    final toDelete = <dynamic>[];
    for (final k in box.keys) {
      final raw = box.get(k) as Map?;
      if (raw?['noteId'] == noteId) toDelete.add(k);
    }
    for (final k in toDelete) {
      await box.delete(k);
    }
  }
}
