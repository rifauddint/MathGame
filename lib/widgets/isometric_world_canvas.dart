import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../models/curriculum.dart';
import '../services/game_sprites.dart';
import 'explorer_3d_painter.dart';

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
    with TickerProviderStateMixin {
  late final AnimationController _ambientController;
  late final AnimationController _travelController;

  int _fromIndex = 0;
  int _toIndex = 0;

  @override
  void initState() {
    super.initState();
    GameSprites.instance.load();
    _fromIndex = widget.selectedIndex;
    _toIndex = widget.selectedIndex;

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    _travelController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(covariant IsometricWorldCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      _fromIndex = oldWidget.selectedIndex.clamp(0, max(0, widget.topics.length - 1));
      _toIndex = widget.selectedIndex.clamp(0, max(0, widget.topics.length - 1));
      _travelController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _ambientController.dispose();
    _travelController.dispose();
    super.dispose();
  }

  List<Offset> _computeCenters(Size size, int count) {
    final centers = <Offset>[];
    if (count == 0) return centers;

    final isWide = size.width > size.height * 1.12;
    if (isWide) {
      // Landscape / Tablet / PC: winding left-to-right archipelago!
      final sidePad = max(76.0, size.width * 0.11);
      final usableW = max(120.0, size.width - sidePad * 2);
      final stepX = count == 1 ? 0.0 : usableW / (count - 1);
      for (var i = 0; i < count; i++) {
        final t = count == 1 ? 0.5 : i / (count - 1);
        final x = sidePad + i * stepX;
        final waveY = sin(t * pi * 2.0 + 0.6) * min(size.height * 0.24, 110.0);
        final y = size.height * 0.50 - waveY;
        centers.add(Offset(x, y));
      }
      return centers;
    }

    // Portrait Phone: winding bottom-to-top archipelago with safe top/bottom padding
    final topPad = max(50.0, size.height * 0.13);
    final bottomPad = max(58.0, size.height * 0.15);
    final usableH = max(80.0, size.height - topPad - bottomPad);
    final stepY = count == 1 ? 0.0 : usableH / (count - 1);

    for (var i = 0; i < count; i++) {
      final t = count == 1 ? 0.5 : i / (count - 1);
      final y = size.height - bottomPad - i * stepY;
      final waveX = sin(t * pi * 2.1 + 0.55) * min(size.width * 0.24, 120.0);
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
            animation: Listenable.merge([
              _ambientController,
              _travelController,
              GameSprites.instance,
            ]),
            builder: (context, _) {
              return CustomPaint(
                size: size,
                painter: _IsometricWorldPainter(
                  topics: widget.topics,
                  centers: centers,
                  selectedIndex: widget.selectedIndex,
                  fromIndex: _fromIndex,
                  toIndex: _toIndex,
                  travelT: Curves.easeInOutCubic.transform(_travelController.value),
                  starsByTopic: widget.starsByTopic,
                  phase: _ambientController.value * 2 * pi,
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
    required this.fromIndex,
    required this.toIndex,
    required this.travelT,
    required this.starsByTopic,
    required this.phase,
  });

  final List<MathTopic> topics;
  final List<Offset> centers;
  final int selectedIndex;
  final int fromIndex;
  final int toIndex;
  final double travelT;
  final Map<String, int> starsByTopic;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Subtle animated ocean waves (transparent over parent sky/ocean gradient)
    final wavePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.13)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    for (var row = 0; row < 6; row++) {
      final baseY = size.height * (0.08 + row * 0.17);
      final path = Path();
      for (var x = 0.0; x <= size.width; x += 24) {
        final y = baseY + sin(x * 0.03 + phase + row) * 3.5;
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, wavePaint);
    }

    // 2. Soft drifting clouds
    _drawCloud(canvas, Offset(size.width * 0.16 + sin(phase * 0.5) * 14, size.height * 0.10), 22);
    _drawCloud(canvas, Offset(size.width * 0.84 + cos(phase * 0.4) * 14, size.height * 0.24), 18);

    // 3. Crystal stepping-stone bridges connecting islands
    for (var i = 0; i < centers.length - 1; i++) {
      final a = centers[i];
      final b = centers[i + 1];
      final unlocked = (starsByTopic[topics[i].id] ?? 0) > 0;
      _drawIsometricBridge(canvas, a, b, unlocked);
    }

    // 4. Draw each floating 2.5D isometric island (back-to-front by Y)
    final order = List.generate(centers.length, (i) => i)
      ..sort((a, b) => centers[a].dy.compareTo(centers[b].dy));

    final bobbedCenters = List<Offset>.generate(centers.length, (idx) {
      final bob = sin(phase + idx * 1.1) * 3.0;
      return centers[idx].translate(0, bob);
    });

    for (final idx in order) {
      final topic = topics[idx];
      final isSelected = idx == selectedIndex;
      final stars = starsByTopic[topic.id] ?? 0;

      _drawIsland(
        canvas: canvas,
        center: bobbedCenters[idx],
        topic: topic,
        isSelected: isSelected,
        stars: stars,
        index: idx,
      );
    }

    // 5. Draw 3D Animated Explorer on top (PixelLab sprite when loaded, else procedural 3D)
    if (bobbedCenters.isNotEmpty) {
      final safeFrom = fromIndex.clamp(0, bobbedCenters.length - 1);
      final safeTo = toIndex.clamp(0, bobbedCenters.length - 1);
      final start = bobbedCenters[safeFrom].translate(0, -4);
      final end = bobbedCenters[safeTo].translate(0, -4);
      final isMoving = travelT < 0.99 && safeFrom != safeTo;
      final currentPos = Offset.lerp(start, end, travelT)!;
      final jumpArc = isMoving ? sin(travelT * pi) * 42.0 : sin(phase * 2.5).abs() * 4.0;
      final facingRight = isMoving ? (end.dx >= start.dx) : true;

      if (isMoving) {
        for (var s = 1; s <= 3; s++) {
          final st = (travelT - s * 0.08).clamp(0.0, 1.0);
          final sp = Offset.lerp(start, end, st)!;
          final sj = sin(st * pi) * 42.0;
          canvas.drawCircle(
            sp.translate(0, -sj - 8),
            (4.5 - s).clamp(1.5, 4.0),
            Paint()..color = const Color(0xFFFEF08A).withValues(alpha: 0.7 - s * 0.18),
          );
        }
      }

      if (GameSprites.instance.isReady) {
        GameSprites.instance.drawExplorer(
          canvas: canvas,
          groundPosition: currentPos,
          jumpHeight: jumpArc,
          walkPhase: travelT,
          idlePhase: phase,
          facingRight: facingRight,
          isMoving: isMoving,
          size: 62.0,
        );
      } else {
        Explorer3DPainter.paint(
          canvas: canvas,
          groundPosition: currentPos,
          jumpHeight: jumpArc,
          walkPhase: travelT,
          idlePhase: phase,
          facingRight: facingRight,
          isMoving: isMoving,
          scale: 1.05,
        );
      }
    }
  }

  void _drawCloud(Canvas canvas, Offset c, double r) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.20);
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

      const rx = 10.0;
      const ry = 5.5;
      const h = 4.5;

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
    final rx = isSelected ? 52.0 : 44.0;
    final ry = isSelected ? 25.0 : 21.0;
    final depth = isSelected ? 20.0 : 16.0;

    // Water shadow ring
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, depth + 8),
        width: rx * 2.1,
        height: ry * 1.85,
      ),
      Paint()..color = const Color(0xFF082F49).withValues(alpha: 0.28),
    );

    // Selection glow aura
    if (isSelected) {
      final pulse = 1.0 + sin(phase * 2) * 0.06;
      canvas.drawOval(
        Rect.fromCenter(
          center: center.translate(0, 3),
          width: rx * 2.3 * pulse,
          height: ry * 2.3 * pulse,
        ),
        Paint()
          ..color = const Color(0xFFFEF08A).withValues(alpha: 0.38)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5,
      );
    }

    final topPt = Offset(center.dx, center.dy - ry);
    final rightPt = Offset(center.dx + rx, center.dy);
    final bottomPt = Offset(center.dx, center.dy + ry);
    final leftPt = Offset(center.dx - rx, center.dy);

    // Left cliff face
    final leftCliff = Path()
      ..moveTo(leftPt.dx, leftPt.dy)
      ..lineTo(bottomPt.dx, bottomPt.dy)
      ..lineTo(bottomPt.dx, bottomPt.dy + depth)
      ..lineTo(leftPt.dx, leftPt.dy + depth * 0.78)
      ..close();
    canvas.drawPath(leftCliff, Paint()..color = const Color(0xFF92400E));

    // Right cliff face (darker 3D shading)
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

    // Highlight rim
    canvas.drawPath(
      topFace,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // Decorative 3D PixelLab pine tree & magic crystal per island
    _drawMiniProp(canvas, center.translate(-rx * 0.44, -ry * 0.12), topic.accentColor, propIndex: 1);
    _drawMiniProp(canvas, center.translate(rx * 0.40, -ry * 0.04), topic.accentColor, propIndex: 2);

    // Stage flag on non-selected islands
    if (!isSelected) {
      final poleTop = center.translate(0, -22);
      canvas.drawLine(
        center.translate(0, -3),
        poleTop,
        Paint()
          ..color = Colors.white
          ..strokeWidth = 2.4,
      );
      final flag = Path()
        ..moveTo(poleTop.dx, poleTop.dy)
        ..lineTo(poleTop.dx + 15, poleTop.dy + 5)
        ..lineTo(poleTop.dx, poleTop.dy + 10)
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
        center: center.translate(0, ry + depth + 10),
        width: tp.width + 16,
        height: 20,
      ),
      const Radius.circular(10),
    );
    canvas.drawRRect(
      pillRect,
      Paint()
        ..color = isSelected
            ? const Color(0xFF0F172A).withValues(alpha: 0.88)
            : const Color(0xFF0F172A).withValues(alpha: 0.56),
    );
    tp.paint(
      canvas,
      Offset(
        pillRect.center.dx - tp.width / 2,
        pillRect.center.dy - tp.height / 2,
      ),
    );
  }

  void _drawMiniProp(Canvas canvas, Offset base, Color accent, {int propIndex = 1}) {
    if (GameSprites.instance.isReady) {
      GameSprites.instance.drawProp(
        canvas,
        propIndex,
        Rect.fromCenter(center: base.translate(0, -11), width: 28, height: 28),
      );
      return;
    }
    canvas.drawRect(
      Rect.fromLTWH(base.dx - 2, base.dy - 5, 4, 5),
      Paint()..color = const Color(0xFF78350F),
    );
    final crown = Path()
      ..moveTo(base.dx, base.dy - 20)
      ..lineTo(base.dx + 7.5, base.dy - 5)
      ..lineTo(base.dx - 7.5, base.dy - 5)
      ..close();
    canvas.drawPath(crown, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(covariant _IsometricWorldPainter oldDelegate) => true;
}
