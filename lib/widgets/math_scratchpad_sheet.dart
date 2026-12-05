import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

class ScratchStroke {
  ScratchStroke({
    required this.points,
    required this.color,
    required this.strokeWidth,
    this.isEraser = false,
  });

  final List<Offset> points;
  final Color color;
  final double strokeWidth;
  final bool isEraser;
}

/// Reusable kid-friendly Math Scratchpad ("Papan Coret-Coret") modal sheet
/// for doing vertical calculations, fractions, and geometry sketches in BOTH
/// Jembatan Ajaib (non-game) and Wonder 2.5D (game) modes.
class MathScratchpadSheet extends StatefulWidget {
  const MathScratchpadSheet({
    super.key,
    required this.questionPrompt,
    required this.strokes,
    required this.accentColor,
  });

  final String questionPrompt;

  /// Mutable list owned by the caller so strokes persist if reopened on the
  /// same question, and clear automatically when advancing to the next question.
  final List<ScratchStroke> strokes;
  final Color accentColor;

  static Future<void> show(
    BuildContext context, {
    required String questionPrompt,
    required List<ScratchStroke> strokes,
    required Color accentColor,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: false, // Prevents swipe-down from fighting drawing strokes!
      backgroundColor: Colors.transparent,
      builder: (_) => MathScratchpadSheet(
        questionPrompt: questionPrompt,
        strokes: strokes,
        accentColor: accentColor,
      ),
    );
  }

  @override
  State<MathScratchpadSheet> createState() => _MathScratchpadSheetState();
}

class _MathScratchpadSheetState extends State<MathScratchpadSheet> {
  static const List<Color> _palette = [
    Color(0xFF0F172A), // Dark ink
    Color(0xFF2563EB), // Blue pen
    Color(0xFFDC2626), // Red highlight
    Color(0xFF059669), // Emerald green
  ];

  Color _selectedColor = _palette[0];
  double _strokeWidth = 3.5;
  bool _isEraser = false;
  ScratchStroke? _activeStroke;

  void _startStroke(Offset localPos) {
    final stroke = ScratchStroke(
      points: [localPos],
      color: _isEraser ? const Color(0xFFFFFDF7) : _selectedColor,
      strokeWidth: _isEraser ? 22.0 : _strokeWidth,
      isEraser: _isEraser,
    );
    setState(() {
      _activeStroke = stroke;
      widget.strokes.add(stroke);
    });
  }

  void _extendStroke(Offset localPos) {
    final stroke = _activeStroke;
    if (stroke == null) return;
    setState(() {
      stroke.points.add(localPos);
    });
  }

  void _endStroke() {
    _activeStroke = null;
  }

  void _undo() {
    if (widget.strokes.isEmpty) return;
    setState(() => widget.strokes.removeLast());
  }

  void _clearAll() {
    if (widget.strokes.isEmpty) return;
    setState(() => widget.strokes.clear());
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    final sheetH = (screenH * 0.78).clamp(400.0, 680.0);

    return Container(
      height: sheetH,
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header with title + Done button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 10, 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: widget.accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    Icons.draw_rounded,
                    color: widget.accentColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Papan Coret-Coret',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.inkDark,
                        ),
                      ),
                      Text(
                        'Tulis hitunganmu di kertas kotak-kotak di bawah',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.accentColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text(
                    'Selesai',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),

          // Active Question Reference Banner
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 14),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: widget.accentColor.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: widget.accentColor.withValues(alpha: 0.25),
              ),
            ),
            child: Text(
              widget.questionPrompt,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppTheme.inkDark,
                height: 1.25,
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Drawing Canvas (Math Notebook Grid Paper)
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFDF7),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFCBD5E1), width: 1.8),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanStart: (d) => _startStroke(d.localPosition),
                  onPanUpdate: (d) => _extendStroke(d.localPosition),
                  onPanEnd: (_) => _endStroke(),
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _ScratchpadPainter(
                      strokes: widget.strokes,
                      revision: widget.strokes.length +
                          widget.strokes.fold(0, (s, e) => s + e.points.length),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Kid-friendly Drawing Toolbar (Wrap ensures 100% visibility & tapability on narrow phones!)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                // Color dots group
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final color in _palette)
                      GestureDetector(
                        onTap: () => setState(() {
                          _selectedColor = color;
                          _isEraser = false;
                        }),
                        child: Container(
                          width: 28,
                          height: 28,
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: (!_isEraser && _selectedColor == color)
                                  ? AppTheme.amber
                                  : Colors.white,
                              width: (!_isEraser && _selectedColor == color)
                                  ? 3
                                  : 1.5,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black12,
                                blurRadius: 3,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),

                // Tools + Undo + Clear All (always clickable, never clipped!)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ToolChip(
                      icon: Icons.line_weight_rounded,
                      label: _strokeWidth > 4 ? 'Tebal' : 'Tipis',
                      active: !_isEraser,
                      onTap: () => setState(() {
                        _isEraser = false;
                        _strokeWidth = _strokeWidth > 4 ? 3.5 : 6.5;
                      }),
                    ),
                    const SizedBox(width: 6),
                    _ToolChip(
                      icon: Icons.auto_fix_normal_rounded,
                      label: 'Hapus',
                      active: _isEraser,
                      activeColor: AppTheme.coral,
                      onTap: () => setState(() => _isEraser = !_isEraser),
                    ),
                    const SizedBox(width: 6),
                    _ToolChip(
                      icon: Icons.undo_rounded,
                      label: 'Undo',
                      active: false,
                      onTap: _undo,
                    ),
                    const SizedBox(width: 6),
                    _ToolChip(
                      icon: Icons.delete_outline_rounded,
                      label: 'Bersihkan',
                      active: true,
                      activeColor: AppTheme.coral,
                      onTap: _clearAll,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolChip extends StatelessWidget {
  const _ToolChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    this.activeColor = AppTheme.oceanMid,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? activeColor.withValues(alpha: 0.14)
              : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? activeColor : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: active ? activeColor : AppTheme.inkMuted,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: active ? activeColor : AppTheme.inkDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScratchpadPainter extends CustomPainter {
  _ScratchpadPainter({
    required this.strokes,
    required this.revision,
  });

  final List<ScratchStroke> strokes;
  final int revision;

  @override
  void paint(Canvas canvas, Size size) {
    // Soft math-notebook grid lines
    final gridPaint = Paint()
      ..color = const Color(0xFF93C5FD).withValues(alpha: 0.28)
      ..strokeWidth = 1.0;
    const step = 28.0;
    for (double x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Draw all freehand strokes smoothly
    for (final s in strokes) {
      if (s.points.isEmpty) continue;
      final paint = Paint()
        ..color = s.color
        ..strokeWidth = s.strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      if (s.points.length == 1) {
        canvas.drawCircle(
          s.points.first,
          s.strokeWidth * 0.5,
          Paint()..color = s.color,
        );
        continue;
      }

      final path = Path()..moveTo(s.points.first.dx, s.points.first.dy);
      for (int i = 1; i < s.points.length; i++) {
        path.lineTo(s.points[i].dx, s.points[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ScratchpadPainter oldDelegate) =>
      oldDelegate.revision != revision;
}
