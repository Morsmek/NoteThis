import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import '../models/note_model.dart';
import '../services/notes_provider.dart';
import '../services/auth_provider.dart';
import '../theme/app_theme.dart';

enum DrawTool { pencil, eraser, line, rect, circle }

class DrawPoint {
  final Offset position;
  final Color color;
  final double size;
  final bool isEnd;
  DrawPoint(this.position, this.color, this.size, {this.isEnd = false});
}

class DrawShape {
  final DrawTool tool;
  final Offset start;
  final Offset end;
  final Color color;
  final double size;
  DrawShape({required this.tool, required this.start, required this.end, required this.color, required this.size});
}

class CanvasState {
  final List<List<DrawPoint>> strokes;
  final List<DrawShape> shapes;
  CanvasState({required this.strokes, required this.shapes});
  CanvasState copyWith({List<List<DrawPoint>>? strokes, List<DrawShape>? shapes}) =>
      CanvasState(strokes: strokes ?? this.strokes, shapes: shapes ?? this.shapes);
}

class DrawingScreen extends StatefulWidget {
  final NoteModel note;
  final String? initialData;
  const DrawingScreen({super.key, required this.note, this.initialData});

  @override
  State<DrawingScreen> createState() => _DrawingScreenState();
}

class _DrawingScreenState extends State<DrawingScreen> {
  DrawTool _tool = DrawTool.pencil;
  Color _color = AppColors.accentPrimary;
  double _brushSize = 4;

  List<List<DrawPoint>> _strokes = [];
  List<DrawPoint> _currentStroke = [];
  List<DrawShape> _shapes = [];
  DrawShape? _currentShape;

  List<CanvasState> _history = [];
  int _historyIndex = -1;

  bool _isSaving = false;

  /// Previously saved canvas (PNG), restored as the base layer so a note's
  /// drawing remains visible and editable when the canvas is reopened.
  ui.Image? _baseImage;

  final GlobalKey _repaintKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadInitialImage();
    _saveHistory();
  }

  Future<void> _loadInitialImage() async {
    final data = widget.initialData;
    if (data == null || data.isEmpty) return;
    try {
      final bytes = base64Decode(data);
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      if (!mounted) return;
      setState(() => _baseImage = frame.image);
    } catch (_) {
      // Corrupt/legacy data — fall back to a blank canvas instead of crashing.
    }
  }

  void _saveHistory() {
    final state = CanvasState(
      strokes: _strokes.map((s) => List<DrawPoint>.from(s)).toList(),
      shapes: List<DrawShape>.from(_shapes),
    );
    if (_historyIndex < _history.length - 1) {
      _history = _history.sublist(0, _historyIndex + 1);
    }
    _history.add(state);
    _historyIndex = _history.length - 1;
  }

  void _undo() {
    if (_historyIndex > 0) {
      setState(() {
        _historyIndex--;
        final s = _history[_historyIndex];
        _strokes = s.strokes.map((s) => List<DrawPoint>.from(s)).toList();
        _shapes = List<DrawShape>.from(s.shapes);
      });
    }
  }

  void _redo() {
    if (_historyIndex < _history.length - 1) {
      setState(() {
        _historyIndex++;
        final s = _history[_historyIndex];
        _strokes = s.strokes.map((s) => List<DrawPoint>.from(s)).toList();
        _shapes = List<DrawShape>.from(s.shapes);
      });
    }
  }

  void _clearCanvas() {
    setState(() {
      _strokes = [];
      _shapes = [];
    });
    _saveHistory();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      // Capture canvas as PNG
      final boundary = _repaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final pngBytes = byteData.buffer.asUint8List();
      // Store as base64 string
      final base64Str = _uint8ListToBase64(pngBytes);

      if (!mounted) return;
      final np = context.read<NotesProvider>();
      final auth = context.read<AuthProvider>();
      final encKey = auth.encryptionKey;
      if (encKey == null) return;
      await np.updateNote(
          widget.note.copyWith(drawing: base64Str),
          encKey);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Canvas saved'),
          backgroundColor: AppColors.statusSuccess,
          duration: Duration(seconds: 1),
        ));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Save failed: $e'),
          backgroundColor: AppColors.statusDanger,
        ));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String _uint8ListToBase64(Uint8List bytes) {
    // Convert to base64 string
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
    final output = StringBuffer();
    var i = 0;
    while (i < bytes.length) {
      final b0 = bytes[i++];
      final b1 = i < bytes.length ? bytes[i++] : 0;
      final b2 = i < bytes.length ? bytes[i++] : 0;
      output.write(chars[(b0 >> 2) & 0x3F]);
      output.write(chars[((b0 & 0x3) << 4) | ((b1 >> 4) & 0xF)]);
      output.write(chars[((b1 & 0xF) << 2) | ((b2 >> 6) & 0x3)]);
      output.write(chars[b2 & 0x3F]);
    }
    final result = output.toString();
    final pad = bytes.length % 3;
    if (pad == 1) return result.substring(0, result.length - 2) + '==';
    if (pad == 2) return result.substring(0, result.length - 1) + '=';
    return result;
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
        title: const Text('Drawing Canvas',
            style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            icon: Icon(Icons.undo,
                color: _historyIndex > 0
                    ? AppColors.textSecondary
                    : AppColors.textTertiary),
            onPressed: _historyIndex > 0 ? _undo : null,
          ),
          IconButton(
            icon: Icon(Icons.redo,
                color: _historyIndex < _history.length - 1
                    ? AppColors.textSecondary
                    : AppColors.textTertiary),
            onPressed: _historyIndex < _history.length - 1 ? _redo : null,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.textSecondary),
            onPressed: () => showDialog(
              context: context,
              builder: (_) => AlertDialog(
                backgroundColor: AppColors.vaultSurface,
                title: const Text('Clear Canvas?',
                    style: TextStyle(color: AppColors.textPrimary)),
                content: const Text('All drawings will be removed.',
                    style: TextStyle(color: AppColors.textSecondary)),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel',
                          style: TextStyle(color: AppColors.textSecondary))),
                  TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _clearCanvas();
                      },
                      child: const Text('Clear',
                          style: TextStyle(color: AppColors.statusDanger))),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(Colors.white)))
                  : const Icon(Icons.check, size: 16),
              label: const Text('Save'),
              style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  textStyle: const TextStyle(fontSize: 13)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildToolbar(),
          Expanded(
            child: RepaintBoundary(
              key: _repaintKey,
              child: GestureDetector(
                onPanStart: _onPanStart,
                onPanUpdate: _onPanUpdate,
                onPanEnd: _onPanEnd,
                child: Container(
                  width: double.infinity,
                  height: double.infinity,
                  color: const Color(0xFF1A1D27),
                  child: CustomPaint(
                    painter: _CanvasPainter(
                      baseImage: _baseImage,
                      strokes: _strokes,
                      currentStroke: _currentStroke,
                      shapes: _shapes,
                      currentShape: _currentShape,
                    ),
                    size: Size.infinite,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolbar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: const BoxDecoration(
        color: AppColors.vaultSurface,
        border: Border(bottom: BorderSide(color: AppColors.vaultBorder)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            // Tools
            ...DrawTool.values.map((t) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: _ToolButton(
                    icon: _toolIcon(t),
                    label: _toolLabel(t),
                    isActive: _tool == t,
                    onTap: () => setState(() => _tool = t),
                  ),
                )),
            const SizedBox(width: 8),
            Container(width: 1, height: 24, color: AppColors.vaultBorder),
            const SizedBox(width: 8),
            // Colors
            ...AppColors.drawColors.map((c) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: GestureDetector(
                    onTap: () => setState(() => _color = c),
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _color == c ? Colors.white : Colors.transparent,
                          width: 2,
                        ),
                        boxShadow: _color == c
                            ? [BoxShadow(color: c.withValues(alpha: 0.5), blurRadius: 4)]
                            : null,
                      ),
                    ),
                  ),
                )),
            const SizedBox(width: 8),
            Container(width: 1, height: 24, color: AppColors.vaultBorder),
            const SizedBox(width: 8),
            // Sizes
            ...[2.0, 4.0, 8.0].map((s) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: GestureDetector(
                    onTap: () => setState(() => _brushSize = s),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: _brushSize == s
                            ? AppColors.accentPrimary.withValues(alpha: 0.2)
                            : AppColors.vaultElevated,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: _brushSize == s
                              ? AppColors.accentPrimary
                              : AppColors.vaultBorder,
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: s + 2,
                          height: s + 2,
                          decoration: BoxDecoration(
                            color: AppColors.textSecondary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  ),
                )),
          ],
        ),
      ),
    );
  }

  IconData _toolIcon(DrawTool t) {
    switch (t) {
      case DrawTool.pencil: return Icons.edit;
      case DrawTool.eraser: return Icons.auto_fix_high;
      case DrawTool.line: return Icons.remove;
      case DrawTool.rect: return Icons.crop_square;
      case DrawTool.circle: return Icons.circle_outlined;
    }
  }

  String _toolLabel(DrawTool t) {
    switch (t) {
      case DrawTool.pencil: return 'Pen';
      case DrawTool.eraser: return 'Erase';
      case DrawTool.line: return 'Line';
      case DrawTool.rect: return 'Rect';
      case DrawTool.circle: return 'Circle';
    }
  }

  void _onPanStart(DragStartDetails d) {
    if (_tool == DrawTool.pencil || _tool == DrawTool.eraser) {
      setState(() {
        _currentStroke = [
          DrawPoint(
            d.localPosition,
            _tool == DrawTool.eraser ? const Color(0xFF1A1D27) : _color,
            _tool == DrawTool.eraser ? _brushSize * 4 : _brushSize,
          )
        ];
      });
    } else {
      setState(() {
        _currentShape = DrawShape(
            tool: _tool,
            start: d.localPosition,
            end: d.localPosition,
            color: _color,
            size: _brushSize);
      });
    }
  }

  void _onPanUpdate(DragUpdateDetails d) {
    if (_tool == DrawTool.pencil || _tool == DrawTool.eraser) {
      setState(() {
        _currentStroke = [
          ..._currentStroke,
          DrawPoint(
            d.localPosition,
            _tool == DrawTool.eraser ? const Color(0xFF1A1D27) : _color,
            _tool == DrawTool.eraser ? _brushSize * 4 : _brushSize,
          ),
        ];
      });
    } else if (_currentShape != null) {
      setState(() {
        _currentShape = DrawShape(
            tool: _tool,
            start: _currentShape!.start,
            end: d.localPosition,
            color: _color,
            size: _brushSize);
      });
    }
  }

  void _onPanEnd(DragEndDetails d) {
    if (_tool == DrawTool.pencil || _tool == DrawTool.eraser) {
      setState(() {
        _strokes = [..._strokes, List<DrawPoint>.from(_currentStroke)];
        _currentStroke = [];
      });
    } else if (_currentShape != null) {
      setState(() {
        _shapes = [..._shapes, _currentShape!];
        _currentShape = null;
      });
    }
    _saveHistory();
  }
}

class _ToolButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  const _ToolButton({required this.icon, required this.label, required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.accentPrimary.withValues(alpha: 0.2)
              : AppColors.vaultElevated,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
              color: isActive ? AppColors.accentPrimary : AppColors.vaultBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14,
                color: isActive ? AppColors.accentPrimary : AppColors.textSecondary),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    color: isActive ? AppColors.accentPrimary : AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _CanvasPainter extends CustomPainter {
  final ui.Image? baseImage;
  final List<List<DrawPoint>> strokes;
  final List<DrawPoint> currentStroke;
  final List<DrawShape> shapes;
  final DrawShape? currentShape;

  _CanvasPainter({
    required this.baseImage,
    required this.strokes,
    required this.currentStroke,
    required this.shapes,
    required this.currentShape,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Restore the previously saved drawing (if any) as the base layer.
    final base = baseImage;
    if (base != null && size.width > 0 && size.height > 0) {
      final src = Rect.fromLTWH(
          0, 0, base.width.toDouble(), base.height.toDouble());
      final dst = Rect.fromLTWH(0, 0, size.width, size.height);
      canvas.drawImageRect(
          base, src, dst, Paint()..filterQuality = FilterQuality.medium);
    }
    // Draw completed strokes
    for (final stroke in strokes) {
      _drawStroke(canvas, stroke);
    }
    // Draw current stroke
    _drawStroke(canvas, currentStroke);
    // Draw shapes
    for (final shape in shapes) {
      _drawShape(canvas, shape);
    }
    // Draw current shape
    if (currentShape != null) {
      _drawShape(canvas, currentShape!);
    }
  }

  void _drawStroke(Canvas canvas, List<DrawPoint> stroke) {
    if (stroke.isEmpty) return;
    for (var i = 0; i < stroke.length - 1; i++) {
      final paint = Paint()
        ..color = stroke[i].color
        ..strokeWidth = stroke[i].size
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      canvas.drawLine(stroke[i].position, stroke[i + 1].position, paint);
    }
    if (stroke.length == 1) {
      final paint = Paint()
        ..color = stroke[0].color
        ..style = PaintingStyle.fill;
      canvas.drawCircle(stroke[0].position, stroke[0].size / 2, paint);
    }
  }

  void _drawShape(Canvas canvas, DrawShape shape) {
    final paint = Paint()
      ..color = shape.color
      ..strokeWidth = shape.size
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    switch (shape.tool) {
      case DrawTool.line:
        canvas.drawLine(shape.start, shape.end, paint);
        break;
      case DrawTool.rect:
        canvas.drawRect(Rect.fromPoints(shape.start, shape.end), paint);
        break;
      case DrawTool.circle:
        canvas.drawOval(Rect.fromPoints(shape.start, shape.end), paint);
        break;
      default:
        break;
    }
  }

  @override
  bool shouldRepaint(_CanvasPainter old) => true;
}
