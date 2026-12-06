import 'dart:math';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import '../models/shop_catalog.dart';

/// Pixel-exact Paperdoll Gear attachment helper calibrated against the measured
/// opaque bounding boxes of all 3 unified 92x92 character sheets (Bima, Lina,
/// Robo-Pi) and `assets/sprites/hero_gear_spritesheet.png` (256x64, 4x64).
class HeroGearRenderer {
  /// Draw back-layer gear (Jetpack, Crystal Wings) BEHIND the character sprite.
  /// Call inside the hero's local canvas space (centered at Offset.zero, already
  /// rotated & scaled by `dirSign * squashX, squashY`).
  static void drawBackGear(
    Canvas canvas, {
    required ui.Image? gearSheet,
    required String equippedGearId,
    required double drawSize,
    required double time,
    bool isJumping = false,
  }) {
    if (gearSheet == null) return;
    final item = ShopCatalog.byId(equippedGearId);
    if (item == null || item.category != ShopCategory.gear || item.isHeadGear) {
      return;
    }

    final paint = Paint()..filterQuality = FilterQuality.none;
    final src = Rect.fromLTWH(item.spriteIndex * 64.0, 0, 64, 64);

    if (item.id == 'gear_jetpack') {
      // Snug on the character's upper back (x = -0.155, y = +0.02)
      final size = drawSize * 0.36;
      final center = Offset(-drawSize * 0.155, drawSize * 0.02);
      // Small animated booster flame when jumping!
      if (isJumping) {
        final flameH = size * (0.28 + 0.12 * sin(time * 36).abs());
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(center.dx - 1, center.dy + size * 0.44),
            width: size * 0.32,
            height: flameH,
          ),
          Paint()..color = const Color(0xFFFDE047),
        );
      }
      canvas.drawImageRect(
        gearSheet,
        src,
        Rect.fromCenter(center: center, width: size, height: size),
        paint,
      );
    } else if (item.id == 'gear_crystal_wings') {
      // Crystal wings anchored right at shoulder blades with gentle flap!
      final size = drawSize * 0.42;
      final flap = sin(time * (isJumping ? 18.0 : 8.0)) * 0.14;
      canvas.save();
      canvas.translate(-drawSize * 0.13, -drawSize * 0.02);
      canvas.rotate(-0.12 + flap);
      canvas.drawImageRect(
        gearSheet,
        src,
        Rect.fromCenter(
          center: Offset(-size * 0.18, -size * 0.14),
          width: size,
          height: size,
        ),
        paint,
      );
      canvas.restore();
    }
  }

  /// Draw front/head-layer gear (Pirate Hat, Wizard Hat) snugly ON the head.
  /// Call inside the hero's local canvas space (centered at Offset.zero, already
  /// rotated & scaled by `dirSign * squashX, squashY`).
  static void drawHeadGear(
    Canvas canvas, {
    required ui.Image? gearSheet,
    required String equippedGearId,
    required double drawSize,
    required int characterIndex,
    double bobOffset = 0.0,
  }) {
    if (gearSheet == null) return;
    final item = ShopCatalog.byId(equippedGearId);
    if (item == null || item.category != ShopCategory.gear || !item.isHeadGear) {
      return;
    }

    // Measured top-of-head Y in 92x92 cells:
    // Bima (0): y=14, Lina (1): y=15, Robo-Pi (2): y=18 (slightly lower dome)
    final charHeadShift = characterIndex == 2
        ? drawSize * 0.038
        : (characterIndex == 1 ? drawSize * 0.012 : 0.0);

    final paint = Paint()..filterQuality = FilterQuality.none;
    final src = Rect.fromLTWH(item.spriteIndex * 64.0, 0, 64, 64);

    if (item.id == 'gear_pirate_hat') {
      // Pirate hat brim sits snugly across forehead/hairline!
      final size = drawSize * 0.40;
      final center = Offset(
        -drawSize * 0.01,
        -drawSize * 0.295 + charHeadShift - bobOffset,
      );
      canvas.drawImageRect(
        gearSheet,
        src,
        Rect.fromCenter(center: center, width: size, height: size),
        paint,
      );
    } else if (item.id == 'gear_wizard_hat') {
      // Wizard hat brim wraps snugly around top of head!
      final size = drawSize * 0.43;
      final center = Offset(
        -drawSize * 0.015,
        -drawSize * 0.345 + charHeadShift - bobOffset,
      );
      canvas.drawImageRect(
        gearSheet,
        src,
        Rect.fromCenter(center: center, width: size, height: size),
        paint,
      );
    }
  }
}
