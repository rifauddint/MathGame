import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../models/curriculum.dart';

class IsometricWorldCanvas extends StatefulWidget {
  const IsometricWorldCanvas({
    super.key,
    required this.topics,
    required this.selectedIndex,
    required this.starsByTopic,
    required this.onSelectIsland,
  });

  final List<MathTopic> topics;
  final int selectedIndex;
  final Map<String, int> starsByTopic;
  final ValueChanged<int> onSelectIsland;

  @override
  State<IsometricWorldCanvas> createState() => _IsometricWorldCanvasState();
}

class _IsometricWorldCanvasState extends State<IsometricWorldCanvas>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<Offset> _computeCenters(Size size, int count) {
    final centers = <Offset>[];
    if (count == 0) return centers;
    final topPad = size.height * 0.20;
    final bottomPad = size.height * 0.16;
    final usableH = max(120.0, size.height - topPad - bottomPad);
    final stepY = count == 1 ? 0.0 : usableH / (count - 1);

    for (var i = 0; i < count; i++) {
      final t = count == 1 ? 0.5 : i / (count - 1);
      // Winding S-curve archipelago path from bottom to top
      final y = size.height - bottomPad - i * stepY;
      final waveX = sin(t * pi * 2.2 + 0.5) * (size.width * 0.23);
      final x = size.width * 0.5 + waveX;
      centers.add(Offset(x, y));
    }
    return centers;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final centers = _computeCenters(size, widget.topics.length);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) {
            final local = details.localPosition;
            for (var i = 0; i < centers.length; i++) {
              if ((local - centers[i]).distance <= 56) {
                widget.onSelectIsland(i);
                return;
              }
            }
          },
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                size: size,
                painter: _IsometricWorldPainter(
                  topics: widget.topics,
                  centers: centers,
                  selectedIndex: widget.selectedIndex,
                  starsByTopic: widget.starsByTopic,
                  phase: _controller.value * 2 * pi,
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _IsometricWorldPainter extends CustomPainter {
  _IsometricWorldPainter({
    required this.topics,
    required this.centers,
    required this.selectedIndex,
    required this.starsByTopic,
    required this.phase,
  });

  final List<MathTopic> topics;
  final List<Offset> centers;
  final int selectedIndex;
  final Map<String, int> starsByTopic;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Ocean Sky Gradient Background
    final bgRect = Offset.zero & size;
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF0EA5E9),
          Color(0xFF0284C7),
          Color(0xFF0369A1),
        ],
      ).createShader(bgRect);
    canvas.drawRect(bgRect, bgPaint);

    // 2. Animated subtle ocean waves
    final wavePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    for (var row = 0; row < 8; row++) {
      final baseY = size.height * (0.1 + row * 0.12);
      final path = Path();
      for (var x = 0.0; x <= size.width; x += 24) {
        final y = baseY + sin(x * 0.03 + phase + row) * 4;
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, wavePaint);
    }

    // 3. Soft drifting clouds
    _drawCloud(canvas, Offset((size.width * 0.18 + sin(phase * 0.5) * 14), size.height * 0.10), 26);
    _drawCloud(canvas, Offset((size.width * 0.80 + cos(phase * 0.4) * 16), size.height * 0.18), 22);

    // 4. Crystal stepping-stone bridges connecting islands
    for (var i = 0; i < centers.length - 1; i++) {
      final a = centers[i];
      final b = centers[i + 1];
      final unlocked = (starsByTopic[topics[i].id] ?? 0) > 0;
      _drawIsometricBridge(canvas, a, b, unlocked);
    }

    // 5. Draw each floating 2.5D isometric island (back-to-front by Y)
    final order = List.generate(centers.length, (i) => i)
      ..sort((a, b) => centers[a].dy.compareTo(centers[b].dy));

    for (final idx in order) {
      final topic = topics[idx];
      final bob = sin(phase + idx * 1.1) * 3.5;
      final center = centers[idx].translate(0, bob);
      final isSelected = idx == selectedIndex;
      final stars = starsByTopic[topic.id] ?? 0;

      _drawIsland(
        canvas: canvas,
        center: center,
        topic: topic,
        isSelected: isSelected,
        stars: stars,
        index: idx,
      );
    }
  }

  void _drawCloud(Canvas canvas, Offset c, double r) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.22);
    canvas.drawCircle(c, r, paint);
    canvas.drawCircle(c.translate(-r * 0.8, 4), r * 0.72, paint);
    canvas.drawCircle(c.translate(r * 0.85, 5), r * 0.68, paint);
  }

  void _drawIsometricBridge(Canvas canvas, Offset a, Offset b, bool lit) {
    const steps = 6;
    for (var s = 1; s < steps; s++) {
      final t = s / steps;
      final p = Offset.lerp(a, b, t)!;
      final tileColor = lit
          ? const Color(0xFFFDE68A)
          : Colors.white.withValues(alpha: 0.45);
      final sideColor = lit
          ? const Color(0xFFD97706)
          : const Color(0xFF0C4A6E).withValues(alpha: 0.5);

      // Tiny extruded isometric plank
      const rx = 11.0;
      const ry = 6.0;
      const h = 5.0;

      final top = Path()
        ..moveTo(p.dx, p.dy - ry)
        ..lineTo(p.dx + rx, p.dy)
        ..lineTo(p.dx, p.dy + ry)
        ..lineTo(p.dx - rx, p.dy)
        ..close();
      final side = Path()
        ..moveTo(p.dx - rx, p.dy)
        ..lineTo(p.dx, p.dy + ry)
        ..lineTo(p.dx + rx, p.dy)
        ..lineTo(p.dx + rx, p.dy + h)
        ..lineTo(p.dx, p.dy + ry + h)
        ..lineTo(p.dx - rx, p.dy + h)
        ..close();

      canvas.drawPath(side, Paint()..color = sideColor);
      canvas.drawPath(top, Paint()..color = tileColor);
    }
  }

  void _drawIsland({
    required Canvas canvas,
    required Offset center,
    required MathTopic topic,
    required bool isSelected,
    required int stars,
    required int index,
  }) {
    final rx = isSelected ? 54.0 : 46.0;
    final ry = isSelected ? 27.0 : 23.0;
    final depth = isSelected ? 22.0 : 18.0;

    // Water shadow ring
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, depth + 9),
        width: rx * 2.15,
        height: ry * 1.9,
      ),
      Paint()..color = const Color(0xFF082F49).withValues(alpha: 0.28),
    );

    // Selection glow aura
    if (isSelected) {
      final pulse = 1.0 + sin(phase * 2) * 0.06;
      canvas.drawOval(
        Rect.fromCenter(
          center: center.translate(0, 4),
          width: rx * 2.35 * pulse,
          height: ry * 2.35 * pulse,
        ),
        Paint()
          ..color = const Color(0xFFFEF08A).withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }

    // Isometric diamond vertices
    final topPt = Offset(center.dx, center.dy - ry);
    final rightPt = Offset(center.dx + rx, center.dy);
    final bottomPt = Offset(center.dx, center.dy + ry);
    final leftPt = Offset(center.dx - rx, center.dy);

    // Left cliff face (rock/earth)
    final leftCliff = Path()
      ..moveTo(leftPt.dx, leftPt.dy)
      ..lineTo(bottomPt.dx, bottomPt.dy)
      ..lineTo(bottomPt.dx, bottomPt.dy + depth)
      ..lineTo(leftPt.dx, leftPt.dy + depth * 0.78)
      ..close();
    canvas.drawPath(leftCliff, Paint()..color = const Color(0xFF92400E));

    // Right cliff face (darker shade for 3D lighting)
    final rightCliff = Path()
      ..moveTo(bottomPt.dx, bottomPt.dy)
      ..lineTo(rightPt.dx, rightPt.dy)
      ..lineTo(rightPt.dx, rightPt.dy + depth * 0.78)
      ..lineTo(bottomPt.dx, bottomPt.dy + depth)
      ..close();
    canvas.drawPath(rightCliff, Paint()..color = const Color(0xFF78350F));

    // Top turf diamond
    final topFace = Path()
      ..moveTo(topPt.dx, topPt.dy)
      ..lineTo(rightPt.dx, rightPt.dy)
      ..lineTo(bottomPt.dx, bottomPt.dy)
      ..lineTo(leftPt.dx, leftPt.dy)
      ..close();
    canvas.drawPath(topFace, Paint()..color = topic.primaryColor);

    // Highlight rim on top edge
    final rimPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawPath(topFace, rimPaint);

    // Decorative 3D mini prop per island
    _drawMiniProp(canvas, center.translate(-rx * 0.38, -ry * 0.2), topic.accentColor);
    _drawMiniProp(canvas, center.translate(rx * 0.34, -ry * 0.1), topic.accentColor);

    // Explorer avatar standing on selected island
    if (isSelected) {
      final hop = sin(phase * 3).abs() * 6;
      _drawExplorerAvatar(canvas, center.translate(0, -10 - hop));
    } else {
      // Stage flag
      final poleTop = center.translate(0, -24);
      canvas.drawLine(
        center.translate(0, -4),
        poleTop,
        Paint()
          ..color = Colors.white
          ..strokeWidth = 2.5,
      );
      final flag = Path()
        ..moveTo(poleTop.dx, poleTop.dy)
        ..lineTo(poleTop.dx + 16, poleTop.dy + 5)
        ..lineTo(poleTop.dx, poleTop.dy + 11)
        ..close();
      canvas.drawPath(
        flag,
        Paint()..color = stars > 0 ? const Color(0xFFFACC15) : Colors.white70,
      );
    }

    // Island label pill underneath
    final labelText = '${index + 1}. ${topic.islandName}';
    final tp = TextPainter(
      text: TextSpan(
        text: labelText,
        style: TextStyle(
          color: Colors.white,
          fontSize: isSelected ? 12 : 11,
          fontWeight: FontWeight.w800,
          shadows: const [
            Shadow(color: Colors.black45, blurRadius: 4, offset: Offset(0, 1)),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final pillRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center.translate(0, ry + depth + 12),
        width: tp.width + 16,
        height: 20,
      ),
      const Radius.circular(10),
    );
    canvas.drawRRect(
      pillRect,
      Paint()
        ..color = isSelected
            ? const Color(0xFF0F172A).withValues(alpha: 0.85)
            : const Color(0xFF0F172A).withValues(alpha: 0.55),
    );
    tp.paint(
      canvas,
      Offset(
        pillRect.center.dx - tp.width / 2,
        pillRect.center.dy - tp.height / 2,
      ),
    );
  }

  void _drawMiniProp(Canvas canvas, Offset base, Color accent) {
    // Little 3D pine / crystal prism
    final trunk = Paint()..color = const Color(0xFF78350F);
    canvas.drawRect(Rect.fromLTWH(base.dx - 2, base.dy - 6, 4, 6), trunk);
    final crown = Path()
      ..moveTo(base.dx, base.dy - 22)
      ..lineTo(base.dx + 8, base.dy - 6)
      ..lineTo(base.dx - 8, base.dy - 6)
      ..close();
    canvas.drawPath(crown, Paint()..color = accent);
  }

  void _drawExplorerAvatar(Canvas canvas, Offset feet) {
    // Cape / Body
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: feet.translate(0, -10), width: 18, height: 18),
      const Radius.circular(6),
    );
    canvas.drawRRect(bodyRect, Paint()..color = const Color(0xFFF97316));

    // Head
    canvas.drawCircle(
      feet.translate(0, -24),
      9.5,
      Paint()..color = const Color(0xFFFDE68A),
    );

    // Explorer hat
    final hat = Path()
      ..moveTo(feet.dx - 11, feet.dy - 29)
      ..lineTo(feet.dx + 11, feet.dy - 29)
      ..lineTo(feet.dx + 6, feet.dy - 36)
      ..lineTo(feet.dx - 6, feet.dy - 36)
      ..close();
    canvas.drawPath(hat, Paint()..color = const Color(0xFF1E293B));

    // Eyes
    final eyePaint = Paint()..color = const Color(0xFF0F172A);
    canvas.drawCircle(feet.translate(-3, -24), 1.5, eyePaint);
    canvas.drawCircle(feet.translate(3, -24), 1.5, eyePaint);
  }

  @override
  bool shouldRepaint(covariant _IsometricWorldPainter oldDelegate) => true;
}
