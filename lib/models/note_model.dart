class NoteModel {
  final String id;
  final String? parentId;
  final String type; // 'note' or 'folder'
  final String title;
  final String content;
  final int order;
  final int createdAt;
  final int updatedAt;
  final bool isExpanded;
  final List<String> attachmentIds;
  final String? drawing;

  NoteModel({
    required this.id,
    required this.parentId,
    required this.type,
    required this.title,
    required this.content,
    required this.order,
    required this.createdAt,
    required this.updatedAt,
    required this.isExpanded,
    required this.attachmentIds,
    required this.drawing,
  });

  NoteModel copyWith({
    String? title,
    String? content,
    bool? isExpanded,
    String? parentId,
    int? order,
    int? updatedAt,
    List<String>? attachmentIds,
    String? drawing,
    bool clearDrawing = false,
  }) {
    return NoteModel(
      id: id,
      parentId: parentId ?? this.parentId,
      type: type,
      title: title ?? this.title,
      content: content ?? this.content,
      order: order ?? this.order,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isExpanded: isExpanded ?? this.isExpanded,
      attachmentIds: attachmentIds ?? this.attachmentIds,
      drawing: clearDrawing ? null : (drawing ?? this.drawing),
    );
  }

  bool get isFolder => type == 'folder';
  bool get isNote => type == 'note';
}
