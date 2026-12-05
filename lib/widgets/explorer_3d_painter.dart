import 'dart:math';
import 'package:material_ui/material_ui.dart';

/// Shared 3D-shaded, articulated Explorer Character renderer with
/// walking/running stride, cape flutter, blinking eyes, and jump shadow.
class Explorer3DPainter {
  static void paint({
    required Canvas canvas,
    required Offset groundPosition,
    required double jumpHeight,
    required double walkPhase,
    required double idlePhase,
    required bool facingRight,
    required bool isMoving,
    double scale = 1.0,
  }) {
    final dir = facingRight ? 1.0 : -1.0;

    // 1. Dynamic 3D ground contact shadow (shrinks & fades when jumping)
    final shadowScale = (1.0 - (jumpHeight / 90.0)).clamp(0.45, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: groundPosition.translate(0, 2 * scale),
        width: 28 * scale * shadowScale,
        height: 11 * scale * shadowScale,
      ),
      Paint()
        ..color = const Color(0xFF0F172A).withValues(alpha: 0.34 * shadowScale),
    );

    canvas.save();
    // Move to character feet (elevated by jumpHeight + subtle breathing)
    final breath = isMoving ? 0.0 : sin(idlePhase * 2) * 1.4 * scale;
    final feet = groundPosition.translate(0, -jumpHeight + breath);
    canvas.translate(feet.dx, feet.dy);
    canvas.scale(scale * dir, scale);

    final stride = isMoving ? sin(walkPhase * 12) : 0.0;
    final armSwing = isMoving ? -stride * 6.5 : sin(idlePhase * 2) * 1.8;
    final capeWave = sin(idlePhase * 4 + (isMoving ? walkPhase * 10 : 0)) * 4.5;

    // 2. Fluttering 3D Adventure Cape (behind body)
    final capePath = Path()
      ..moveTo(-5, -26)
      ..quadraticBezierTo(-18 - (isMoving ? 6 : 0), -18 + capeWave * 0.5, -20 - (isMoving ? 5 : 0), -6 + capeWave)
      ..lineTo(-7, -8 + capeWave * 0.4)
      ..close();
    final capePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFEF4444), Color(0xFFB91C1C)],
      ).createShader(const Rect.fromLTWH(-26, -28, 24, 26));
    canvas.drawPath(capePath, capePaint);

    // 3. Back leg & boot (darker shade for depth)
    _drawLeg(
      canvas: canvas,
      hip: const Offset(-3, -11),
      footOffset: Offset(-stride * 6.5, max(0.0, stride * 3.0)),
      pantColor: const Color(0xFF1E3A8A),
      bootColor: const Color(0xFF451A03),
    );

    // 4. 3D Backpack (visible behind torso)
    final packRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-12.5, -27, 8, 13),
      const Radius.circular(3.5),
    );
    canvas.drawRRect(
      packRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFD97706), Color(0xFF92400E)],
        ).createShader(packRect.outerRect),
    );
    // Golden buckle on backpack
    canvas.drawRect(
      const Rect.fromLTWH(-11, -22, 4, 2.5),
      Paint()..color = const Color(0xFFFDE047),
    );

    // 5. Front leg & boot
    _drawLeg(
      canvas: canvas,
      hip: const Offset(3, -11),
      footOffset: Offset(stride * 6.5, max(0.0, -stride * 3.0)),
      pantColor: const Color(0xFF2563EB),
      bootColor: const Color(0xFF78350F),
    );

    // 6. 3D Shaded Cylindrical Torso (Adventurer tunic with radial highlight)
    final torsoRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(0, -19), width: 18, height: 18),
      const Radius.circular(7),
    );
    canvas.drawRRect(
      torsoRect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0.35, -0.35),
          radius: 0.95,
          colors: [Color(0xFFFB923C), Color(0xFFEA580C), Color(0xFFC2410C)],
        ).createShader(torsoRect.outerRect),
    );
    // Diagonal golden explorer sash
    canvas.drawLine(
      const Offset(-6, -26),
      const Offset(6, -12),
      Paint()
        ..color = const Color(0xFFFDE047)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    // 7. Front Swinging Arm + Glowing Magic Compass
    final handPos = Offset(7 + armSwing * 0.7, -15 + (isMoving ? -stride.abs() * 2 : 0));
    canvas.drawLine(
      const Offset(4, -23),
      handPos,
      Paint()
        ..color = const Color(0xFFFB923C)
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round,
    );
    // Hand
    canvas.drawCircle(handPos, 2.8, Paint()..color = const Color(0xFFFDE68A));
    // Glowing compass orb
    canvas.drawCircle(
      handPos.translate(3.5, -1),
      3.5,
      Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.45),
    );
    canvas.drawCircle(
      handPos.translate(3.5, -1),
      2.0,
      Paint()..color = const Color(0xFFFEF08A),
    );

    // 8. 3D Shaded Head (Radial gradient sphere)
    const headCenter = Offset(0.5, -35);
    canvas.drawCircle(
      headCenter,
      10.5,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0.35, -0.35),
          radius: 0.9,
          colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A), Color(0xFFF59E0B)],
        ).createShader(Rect.fromCircle(center: headCenter, radius: 11)),
    );

    // Rosy cheek
    canvas.drawCircle(
      headCenter.translate(5.5, 2.2),
      2.2,
      Paint()..color = const Color(0xFFFB7185).withValues(alpha: 0.45),
    );

    // Expressive eyes (periodic blink)
    final isBlinking = sin(idlePhase * 0.85) > 0.97;
    final eyePaint = Paint()
      ..color = const Color(0xFF0F172A)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    if (isBlinking) {
      canvas.drawLine(headCenter.translate(1.2, -0.5), headCenter.translate(3.8, -0.5), eyePaint);
      canvas.drawLine(headCenter.translate(6.0, -0.5), headCenter.translate(8.4, -0.5), eyePaint);
    } else {
      canvas.drawCircle(headCenter.translate(2.5, -0.8), 1.7, eyePaint);
      canvas.drawCircle(headCenter.translate(7.2, -0.8), 1.7, eyePaint);
      // Tiny eye specular highlights
      final shine = Paint()..color = Colors.white;
      canvas.drawCircle(headCenter.translate(3.0, -1.3), 0.6, shine);
      canvas.drawCircle(headCenter.translate(7.7, -1.3), 0.6, shine);
    }

    // Cheerful smile
    final smile = Path()
      ..moveTo(headCenter.dx + 2.5, headCenter.dy + 3.2)
      ..quadraticBezierTo(
        headCenter.dx + 5.0,
        headCenter.dy + 5.4,
        headCenter.dx + 7.2,
        headCenter.dy + 3.0,
      );
    canvas.drawPath(
      smile,
      Paint()
        ..color = const Color(0xFF9A3412)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );

    // 9. 3D Explorer Helmet / Pith Hat with brim & specular shine
    // Brim
    canvas.drawOval(
      Rect.fromCenter(center: headCenter.translate(0, -7.2), width: 26, height: 7),
      Paint()..color = const Color(0xFF1E293B),
    );
    // Dome
    final domeRect = Rect.fromCenter(center: headCenter.translate(0, -10.5), width: 18, height: 12);
    canvas.drawArc(
      domeRect,
      pi,
      pi,
      true,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0.3, -0.5),
          radius: 0.9,
          colors: [Color(0xFF64748B), Color(0xFF334155), Color(0xFF0F172A)],
        ).createShader(domeRect),
    );
    // Golden hat band + star emblem
    canvas.drawRect(
      Rect.fromCenter(center: headCenter.translate(0, -8.8), width: 17.5, height: 2.4),
      Paint()..color = const Color(0xFFFACC15),
    );

    canvas.restore();
  }

  static void _drawLeg({
    required Canvas canvas,
    required Offset hip,
    required Offset footOffset,
    required Color pantColor,
    required Color bootColor,
  }) {
    final foot = Offset(hip.dx + footOffset.dx, -2 - footOffset.dy);
    canvas.drawLine(
      hip,
      foot,
      Paint()
        ..color = pantColor
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round,
    );
    // 3D Boot
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: foot.translate(1.5, 0.5), width: 7.5, height: 4.5),
        const Radius.circular(2.2),
      ),
      Paint()..color = bootColor,
    );
  }
}
