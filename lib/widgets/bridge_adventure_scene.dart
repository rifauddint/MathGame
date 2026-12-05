import 'dart:math';
import 'package:material_ui/material_ui.dart';

/// Live 2.5D isometric bridge-building progress scene shown during gameplay.
/// Every correct answer drops a crystal bridge tile into place and hops the explorer forward.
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
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 112,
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
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            size: Size.infinite,
            painter: _BridgePainter(
              totalSteps: widget.totalSteps,
              completedSteps: widget.completedSteps,
              islandColor: widget.islandColor,
              phase: _controller.value * 2 * pi,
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
    required this.completedSteps,
    required this.islandColor,
    required this.phase,
    required this.celebrating,
  });

  final int totalSteps;
  final int completedSteps;
  final Color islandColor;
  final double phase;
  final bool celebrating;

  @override
  void paint(Canvas canvas, Size size) {
    final waterY = size.height * 0.78;
    // Ocean bottom strip
    canvas.drawRect(
      Rect.fromLTWH(0, waterY, size.width, size.height - waterY),
      Paint()..color = const Color(0xFF0369A1),
    );

    // Left start cliff & right treasure cliff
    const cliffW = 54.0;
    final bridgeY = size.height * 0.60;

    _drawCliff(canvas, Rect.fromLTWH(0, bridgeY, cliffW, size.height - bridgeY), islandColor);
    _drawCliff(
      canvas,
      Rect.fromLTWH(size.width - cliffW, bridgeY, cliffW, size.height - bridgeY),
      islandColor,
    );

    // Bridge gap planks
    final gapStart = cliffW + 6;
    final gapEnd = size.width - cliffW - 6;
    final gapWidth = max(20.0, gapEnd - gapStart);
    final plankW = (gapWidth / max(1, totalSteps)) - 6;

    double explorerX = cliffW * 0.55;
    for (var i = 0; i < totalSteps; i++) {
      final px = gapStart + i * (plankW + 6);
      final built = i < completedSteps;

      if (built) {
        // 3D extruded glowing crystal plank
        final sideRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(px, bridgeY + 5, plankW, 11),
          const Radius.circular(4),
        );
        canvas.drawRRect(sideRect, Paint()..color = const Color(0xFFD97706));

        final topRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(px, bridgeY, plankW, 10),
          const Radius.circular(4),
        );
        canvas.drawRRect(topRect, Paint()..color = const Color(0xFFFDE047));

        explorerX = px + plankW / 2;
      } else {
        // Ghost outline waiting to be built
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

    if (completedSteps >= totalSteps) {
      explorerX = size.width - cliffW * 0.65;
    }

    // Treasure chest on right cliff
    final chestX = size.width - cliffW * 0.38;
    _drawChest(canvas, Offset(chestX, bridgeY));

    // Explorer avatar
    final hop = celebrating ? sin(phase * 4).abs() * 12 : sin(phase * 2).abs() * 3;
    _drawAvatar(canvas, Offset(explorerX, bridgeY - hop));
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

  void _drawAvatar(Canvas canvas, Offset feet) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: feet.translate(0, -10), width: 16, height: 16),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFFF97316),
    );
    canvas.drawCircle(
      feet.translate(0, -23),
      8.5,
      Paint()..color = const Color(0xFFFDE68A),
    );
    canvas.drawRect(
      Rect.fromCenter(center: feet.translate(0, -30), width: 16, height: 5),
      Paint()..color = const Color(0xFF1E293B),
    );
    final eye = Paint()..color = const Color(0xFF0F172A);
    canvas.drawCircle(feet.translate(2, -23), 1.4, eye);
    canvas.drawCircle(feet.translate(5, -23), 1.4, eye);
  }

  @override
  bool shouldRepaint(covariant _BridgePainter oldDelegate) => true;
}
