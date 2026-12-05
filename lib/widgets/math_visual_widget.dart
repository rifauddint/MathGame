import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../models/question.dart';
import '../theme/app_theme.dart';

/// Renders interactive 2.5D/3D visual math manipulatives tailored to the question.
class MathVisualWidget extends StatefulWidget {
  const MathVisualWidget({
    super.key,
    required this.spec,
    required this.accentColor,
  });

  final MathVisualSpec spec;
  final Color accentColor;

  @override
  State<MathVisualWidget> createState() => _MathVisualWidgetState();
}

class _MathVisualWidgetState extends State<MathVisualWidget> {
  bool _highlightTopLayer = false;

  @override
  Widget build(BuildContext context) {
    if (widget.spec.type == MathVisualType.none) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: switch (widget.spec.type) {
        MathVisualType.cuboid3D => _buildCuboid3D(),
        MathVisualType.fractionBars => _buildFractionBars(),
        MathVisualType.speedTrack => _buildSpeedTrack(),
        MathVisualType.barChart => _buildBarChart(),
        MathVisualType.numberLine => _buildNumberCards(),
        MathVisualType.geometry2D => _buildGeometry2D(),
        MathVisualType.none => const SizedBox.shrink(),
      },
    );
  }

  Widget _buildCuboid3D() {
    final length = (widget.spec.data['length'] as int?) ?? 3;
    final width = (widget.spec.data['width'] as int?) ?? 3;
    final height = (widget.spec.data['height'] as int?) ?? 3;
    final unit = (widget.spec.data['unit'] as String?) ?? 'cm';

    return Column(
      children: [
        GestureDetector(
          onTap: () => setState(() => _highlightTopLayer = !_highlightTopLayer),
          child: SizedBox(
            height: 150,
            width: double.infinity,
            child: CustomPaint(
              painter: _IsometricCuboidPainter(
                length: length,
                width: width,
                height: height,
                highlightTopLayer: _highlightTopLayer,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _dimChip('p = $length $unit', AppTheme.sapphire),
            const SizedBox(width: 8),
            _dimChip('l = $width $unit', AppTheme.emerald),
            const SizedBox(width: 8),
            _dimChip('t = $height $unit', AppTheme.coral),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Ketuk bangun 3D untuk menyorot lapisan atas',
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
      ],
    );
  }

  Widget _dimChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }

  Widget _buildFractionBars() {
    final aNum = (widget.spec.data['aNum'] as int?) ?? 1;
    final aDen = max(1, (widget.spec.data['aDen'] as int?) ?? 4);
    final bNum = (widget.spec.data['bNum'] as int?) ?? 1;
    final bDen = max(1, (widget.spec.data['bDen'] as int?) ?? 4);
    final op = (widget.spec.data['op'] as String?) ?? '+';

    return Column(
      children: [
        _fractionBarRow('$aNum/$aDen', aNum, aDen, AppTheme.coral),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            op,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppTheme.inkDark,
            ),
          ),
        ),
        _fractionBarRow('$bNum/$bDen', bNum, bDen, AppTheme.sapphire),
      ],
    );
  }

  Widget _fractionBarRow(String label, int filled, int total, Color color) {
    final clampedTotal = min(total, 12);
    final clampedFilled = min(filled, clampedTotal);
    return Row(
      children: [
        SizedBox(
          width: 44,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: color,
              fontSize: 14,
            ),
          ),
        ),
        Expanded(
          child: Row(
            children: List.generate(clampedTotal, (i) {
              final isFilled = i < clampedFilled;
              return Expanded(
                child: Container(
                  height: 26,
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  decoration: BoxDecoration(
                    color: isFilled ? color : Colors.white,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: color.withValues(alpha: 0.5)),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildSpeedTrack() {
    final speed = widget.spec.data['speed']?.toString() ?? '-';
    final time = widget.spec.data['time']?.toString() ?? '-';
    final distance = widget.spec.data['distance']?.toString() ?? '-';

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _infoPill(Icons.speed_rounded, 'Kecepatan', speed, AppTheme.amber),
            _infoPill(Icons.timer_rounded, 'Waktu', time, AppTheme.sapphire),
            _infoPill(Icons.route_rounded, 'Jarak', distance, AppTheme.emerald),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Icon(Icons.sailing_rounded, color: AppTheme.oceanMid, size: 26),
            const SizedBox(width: 6),
            Expanded(
              child: Container(
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  gradient: const LinearGradient(
                    colors: [AppTheme.oceanLight, AppTheme.amber],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.flag_rounded, color: AppTheme.coral, size: 24),
          ],
        ),
      ],
    );
  }

  Widget _infoPill(IconData icon, String title, String value, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 2),
            Text(title, style: const TextStyle(fontSize: 10, color: AppTheme.inkMuted)),
            Text(
              value,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBarChart() {
    final labels = (widget.spec.data['labels'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();
    final values = (widget.spec.data['values'] as List<dynamic>? ?? [])
        .map((e) => (e as num).toInt())
        .toList();
    final title = widget.spec.data['title']?.toString() ?? 'Diagram Data';
    final maxVal = values.isEmpty ? 1 : values.reduce(max);

    return Column(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13,
            color: AppTheme.inkDark,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 104,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(values.length, (i) {
              final ratio = maxVal == 0 ? 0.0 : values[i] / maxVal;
              return Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '${values[i]}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.lavender,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      height: max(12.0, 62 * ratio),
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(8),
                        ),
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFA78BFA), AppTheme.lavender],
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      i < labels.length ? labels[i] : '',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.inkMuted,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildNumberCards() {
    final label = widget.spec.data['highlightLabel']?.toString() ?? '';
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.auto_awesome_rounded, color: widget.accentColor, size: 22),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: widget.accentColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGeometry2D() {
    final shape = widget.spec.data['shape']?.toString() ?? 'rectangle';
    final baseLabel = widget.spec.data['base']?.toString() ?? '';
    final heightLabel = widget.spec.data['height']?.toString() ?? '';
    final topLabel = widget.spec.data['top']?.toString();

    return Column(
      children: [
        SizedBox(
          height: 126,
          width: double.infinity,
          child: CustomPaint(
            painter: _Geometry2DPainter(
              shape: shape,
              color: widget.accentColor,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            if (topLabel != null) _dimChip('atas = $topLabel', AppTheme.lavender),
            _dimChip(
              shape == 'rectangle' ? 'p = $baseLabel' : 'alas = $baseLabel',
              AppTheme.sapphire,
            ),
            _dimChip(
              shape == 'rectangle' ? 'l = $heightLabel' : 't = $heightLabel',
              AppTheme.coral,
            ),
          ],
        ),
      ],
    );
  }
}

/// True isometric 3D unit-cube stack renderer for Volume Kubus & Balok!
class _IsometricCuboidPainter extends CustomPainter {
  _IsometricCuboidPainter({
    required this.length,
    required this.width,
    required this.height,
    required this.highlightTopLayer,
  });

  final int length;
  final int width;
  final int height;
  final bool highlightTopLayer;

  @override
  void paint(Canvas canvas, Size size) {
    // Cap visual subdivisions at 5 per axis so large cuboids stay crisp & readable
    final nx = min(length, 5);
    final ny = min(width, 5);
    final nz = min(height, 5);

    final maxSpan = max(nx + ny, nz * 1.6);
    final cubeSize = min(size.width / (maxSpan * 1.35), size.height / (maxSpan * 1.15));
    final dx = cubeSize * 0.86;
    final dy = cubeSize * 0.48;

    final originX = size.width / 2 + (ny - nx) * dx * 0.5;
    final originY = size.height * 0.72 + (nz * cubeSize * 0.30);

    // Draw back-to-front (painter's algorithm)
    for (var z = 0; z < nz; z++) {
      for (var y = 0; y < ny; y++) {
        for (var x = 0; x < nx; x++) {
          final sx = originX + (x - y) * dx;
          final sy = originY + (x + y) * dy - z * cubeSize * 0.92;
          final isTop = z == nz - 1 && highlightTopLayer;
          _drawIsoCube(canvas, Offset(sx, sy), dx, dy, cubeSize * 0.92, isTop);
        }
      }
    }
  }

  void _drawIsoCube(
    Canvas canvas,
    Offset c,
    double dx,
    double dy,
    double h,
    bool highlight,
  ) {
    final topColor = highlight ? const Color(0xFFFDE047) : const Color(0xFF60A5FA);
    final leftColor = highlight ? const Color(0xFFF59E0B) : const Color(0xFF2563EB);
    final rightColor = highlight ? const Color(0xFFD97706) : const Color(0xFF1D4ED8);
    final stroke = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;

    // Top face
    final top = Path()
      ..moveTo(c.dx, c.dy - dy - h)
      ..lineTo(c.dx + dx, c.dy - h)
      ..lineTo(c.dx, c.dy + dy - h)
      ..lineTo(c.dx - dx, c.dy - h)
      ..close();

    // Left face
    final left = Path()
      ..moveTo(c.dx - dx, c.dy - h)
      ..lineTo(c.dx, c.dy + dy - h)
      ..lineTo(c.dx, c.dy + dy)
      ..lineTo(c.dx - dx, c.dy)
      ..close();

    // Right face
    final right = Path()
      ..moveTo(c.dx + dx, c.dy - h)
      ..lineTo(c.dx, c.dy + dy - h)
      ..lineTo(c.dx, c.dy + dy)
      ..lineTo(c.dx + dx, c.dy)
      ..close();

    canvas.drawPath(left, Paint()..color = leftColor);
    canvas.drawPath(right, Paint()..color = rightColor);
    canvas.drawPath(top, Paint()..color = topColor);

    canvas.drawPath(left, stroke);
    canvas.drawPath(right, stroke);
    canvas.drawPath(top, stroke);
  }

  @override
  bool shouldRepaint(covariant _IsometricCuboidPainter oldDelegate) =>
      oldDelegate.length != length ||
      oldDelegate.width != width ||
      oldDelegate.height != height ||
      oldDelegate.highlightTopLayer != highlightTopLayer;
}

class _Geometry2DPainter extends CustomPainter {
  _Geometry2DPainter({required this.shape, required this.color});

  final String shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final topY = 16.0;
    final bottomY = size.height - 14.0;
    final halfW = min(size.width * 0.34, 96.0);

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          color.withValues(alpha: 0.25),
          color.withValues(alpha: 0.45),
        ],
      ).createShader(Offset.zero & size);

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeJoin = StrokeJoin.round;

    final heightPaint = Paint()
      ..color = AppTheme.coral
      ..strokeWidth = 2.0;

    final path = Path();
    if (shape == 'triangle') {
      path
        ..moveTo(cx, topY)
        ..lineTo(cx + halfW, bottomY)
        ..lineTo(cx - halfW, bottomY)
        ..close();
      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, strokePaint);
      _drawDashedLine(canvas, Offset(cx, topY), Offset(cx, bottomY), heightPaint);
      // Right-angle marker
      canvas.drawRect(
        Rect.fromLTWH(cx, bottomY - 10, 10, 10),
        Paint()
          ..color = AppTheme.coral
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    } else if (shape == 'parallelogram') {
      final skew = halfW * 0.35;
      path
        ..moveTo(cx - halfW + skew, topY)
        ..lineTo(cx + halfW + skew * 0.4, topY)
        ..lineTo(cx + halfW - skew * 0.6, bottomY)
        ..lineTo(cx - halfW, bottomY)
        ..close();
      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, strokePaint);
      _drawDashedLine(
        canvas,
        Offset(cx - halfW + skew, topY),
        Offset(cx - halfW + skew, bottomY),
        heightPaint,
      );
    } else if (shape == 'trapezoid') {
      final topHalf = halfW * 0.58;
      path
        ..moveTo(cx - topHalf, topY)
        ..lineTo(cx + topHalf, topY)
        ..lineTo(cx + halfW, bottomY)
        ..lineTo(cx - halfW, bottomY)
        ..close();
      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, strokePaint);
      _drawDashedLine(
        canvas,
        Offset(cx - topHalf, topY),
        Offset(cx - topHalf, bottomY),
        heightPaint,
      );
    } else {
      // Rectangle
      final rect = Rect.fromLTRB(cx - halfW, topY, cx + halfW, bottomY);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        fillPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        strokePaint,
      );
    }
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    const dashLen = 5.0;
    const gapLen = 4.0;
    final total = (end - start).distance;
    final dir = (end - start) / (total == 0 ? 1 : total);
    var dist = 0.0;
    while (dist < total) {
      final segEnd = min(dist + dashLen, total);
      canvas.drawLine(start + dir * dist, start + dir * segEnd, paint);
      dist += dashLen + gapLen;
    }
  }

  @override
  bool shouldRepaint(covariant _Geometry2DPainter oldDelegate) =>
      oldDelegate.shape != shape || oldDelegate.color != color;
}
