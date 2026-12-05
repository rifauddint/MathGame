import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../services/game_sprites.dart';
import 'explorer_3d_painter.dart';

/// Live 2.5D isometric bridge-building progress scene shown during gameplay.
/// Every correct answer drops a glowing crystal bridge tile and smoothly leaps
/// the 3D Explorer forward across the chasm.
class BridgeAdventureScene extends StatefulWidget {
  const BridgeAdventureScene({
    super.key,
    required this.totalSteps,
    required this.completedSteps,
    required this.islandColor,
    required this.celebrating,
  });

  final int totalSteps;
  final int completedSteps;
  final Color islandColor;
  final bool celebrating;

  @override
  State<BridgeAdventureScene> createState() => _BridgeAdventureSceneState();
}

class _BridgeAdventureSceneState extends State<BridgeAdventureScene>
    with TickerProviderStateMixin {
  late final AnimationController _ambientController;
  late final AnimationController _hopController;

  int _prevStep = 0;

  @override
  void initState() {
    super.initState();
    GameSprites.instance.load();
    _prevStep = widget.completedSteps;
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
    _hopController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(covariant BridgeAdventureScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.completedSteps != widget.completedSteps) {
      _prevStep = oldWidget.completedSteps;
      _hopController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _ambientController.dispose();
    _hopController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 118,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF38BDF8), Color(0xFF0284C7)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0284C7).withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _ambientController,
          _hopController,
          GameSprites.instance,
        ]),
        builder: (context, _) {
          return CustomPaint(
            size: Size.infinite,
            painter: _BridgePainter(
              totalSteps: widget.totalSteps,
              prevSteps: _prevStep,
              completedSteps: widget.completedSteps,
              hopT: Curves.easeInOutCubic.transform(_hopController.value),
              islandColor: widget.islandColor,
              phase: _ambientController.value * 2 * pi,
              celebrating: widget.celebrating,
            ),
          );
        },
      ),
    );
  }
}

class _BridgePainter extends CustomPainter {
  _BridgePainter({
    required this.totalSteps,
    required this.prevSteps,
    required this.completedSteps,
    required this.hopT,
    required this.islandColor,
    required this.phase,
    required this.celebrating,
  });

  final int totalSteps;
  final int prevSteps;
  final int completedSteps;
  final double hopT;
  final Color islandColor;
  final double phase;
  final bool celebrating;

  double _stepX(int step, double width, double cliffW, double gapStart, double plankW) {
    if (step <= 0) return cliffW * 0.55;
    if (step >= totalSteps) return width - cliffW * 0.65;
    return gapStart + (step - 1) * (plankW + 6) + plankW / 2;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final waterY = size.height * 0.80;
    canvas.drawRect(
      Rect.fromLTWH(0, waterY, size.width, size.height - waterY),
      Paint()..color = const Color(0xFF0369A1),
    );

    const cliffW = 54.0;
    final bridgeY = size.height * 0.64;

    _drawCliff(canvas, Rect.fromLTWH(0, bridgeY, cliffW, size.height - bridgeY), islandColor);
    _drawCliff(
      canvas,
      Rect.fromLTWH(size.width - cliffW, bridgeY, cliffW, size.height - bridgeY),
      islandColor,
    );

    final gapStart = cliffW + 6;
    final gapEnd = size.width - cliffW - 6;
    final gapWidth = max(20.0, gapEnd - gapStart);
    final plankW = (gapWidth / max(1, totalSteps)) - 6;

    for (var i = 0; i < totalSteps; i++) {
      final px = gapStart + i * (plankW + 6);
      final built = i < completedSteps;

      if (built) {
        final isNewest = i == completedSteps - 1 && hopT < 0.99;
        final dropOffset = isNewest ? (1.0 - hopT) * -14.0 : 0.0;

        final sideRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(px, bridgeY + 5 + dropOffset, plankW, 11),
          const Radius.circular(4),
        );
        canvas.drawRRect(sideRect, Paint()..color = const Color(0xFFD97706));

        final topRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(px, bridgeY + dropOffset, plankW, 10),
          const Radius.circular(4),
        );
        canvas.drawRRect(topRect, Paint()..color = const Color(0xFFFDE047));
      } else {
        final ghost = RRect.fromRectAndRadius(
          Rect.fromLTWH(px, bridgeY + 2, plankW, 8),
          const Radius.circular(4),
        );
        canvas.drawRRect(
          ghost,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
    }

    // Treasure chest on right cliff
    _drawChest(canvas, Offset(size.width - cliffW * 0.35, bridgeY));

    // Smoothly animated 3D Explorer hopping across the bridge!
    final fromX = _stepX(prevSteps, size.width, cliffW, gapStart, plankW);
    final toX = _stepX(completedSteps, size.width, cliffW, gapStart, plankW);
    final isHopping = hopT < 0.99 && prevSteps != completedSteps;
    final currentX = fromX + (toX - fromX) * hopT;
    final jumpH = isHopping
        ? sin(hopT * pi) * 28.0
        : (celebrating ? sin(phase * 4).abs() * 14.0 : 0.0);

    if (GameSprites.instance.isReady) {
      GameSprites.instance.drawExplorer(
        canvas: canvas,
        groundPosition: Offset(currentX, bridgeY + 2),
        jumpHeight: jumpH,
        walkPhase: hopT,
        idlePhase: phase,
        facingRight: true,
        isMoving: isHopping || celebrating,
        size: 56.0,
      );
    } else {
      Explorer3DPainter.paint(
        canvas: canvas,
        groundPosition: Offset(currentX, bridgeY + 2),
        jumpHeight: jumpH,
        walkPhase: hopT,
        idlePhase: phase,
        facingRight: true,
        isMoving: isHopping,
        scale: 0.92,
      );
    }
  }

  void _drawCliff(Canvas canvas, Rect rect, Color topColor) {
    canvas.drawRect(rect, Paint()..color = const Color(0xFF78350F));
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(rect.left, rect.top, rect.width, 14),
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      ),
      Paint()..color = topColor,
    );
  }

  void _drawChest(Canvas canvas, Offset base) {
    if (GameSprites.instance.isReady) {
      GameSprites.instance.drawProp(
        canvas,
        0,
        Rect.fromCenter(center: base.translate(0, -16), width: 38, height: 38),
      );
      return;
    }
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: base.translate(0, -10), width: 24, height: 18),
      const Radius.circular(4),
    );
    canvas.drawRRect(rect, Paint()..color = const Color(0xFFB45309));
    canvas.drawRect(
      Rect.fromCenter(center: base.translate(0, -11), width: 24, height: 4),
      Paint()..color = const Color(0xFFFACC15),
    );
    canvas.drawCircle(base.translate(0, -10), 3, Paint()..color = const Color(0xFFFEF08A));
  }

  @override
  bool shouldRepaint(covariant _BridgePainter oldDelegate) => true;
}
