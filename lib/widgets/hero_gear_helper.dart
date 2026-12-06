import 'dart:math';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import '../models/shop_catalog.dart';

/// 1:1 Modular Paperdoll Gear Renderer powered by Official PixelLab Character
/// Equipment layers (`assets/sprites/hero_gear_spritesheet.png`, 368x92, 4x92).
///
/// Every item layer is generated directly on the exact same 92x92 mannequin
/// skeleton as our hatless base characters (Bima, Lina, Robo-Pi), so drawing
/// the gear layer in the IDENTICAL `drawSize x drawSize` Rect snaps pixel-for-
/// pixel onto the character with zero double hats or floating offsets!
class HeroGearRenderer {
  static const double _cell = 92.0;

  /// Draw back-layer gear (Jetpack, Crystal Wings) BEHIND the character sprite.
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

    final src = Rect.fromLTWH(item.spriteIndex * _cell, 0, _cell, _cell);
    final dst = Rect.fromCenter(
      center: Offset.zero,
      width: drawSize,
      height: drawSize,
    );

    // Small animated booster flame under Jetpack when jumping!
    if (item.id == 'gear_jetpack' && isJumping) {
      final flameH = drawSize * (0.10 + 0.04 * sin(time * 36).abs());
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(-drawSize * 0.14, drawSize * 0.17),
          width: drawSize * 0.10,
          height: flameH,
        ),
        Paint()..color = const Color(0xFFFDE047),
      );
    }

    if (item.id == 'gear_crystal_wings') {
      // Gentle magical wing flutter around shoulder anchor
      final flap = sin(time * (isJumping ? 16.0 : 7.5)) * 0.05;
      canvas.save();
      canvas.rotate(flap);
      canvas.drawImageRect(
        gearSheet,
        src,
        dst,
        Paint()..filterQuality = FilterQuality.none,
      );
      canvas.restore();
      return;
    }

    canvas.drawImageRect(
      gearSheet,
      src,
      dst,
      Paint()..filterQuality = FilterQuality.none,
    );
  }

  /// Draw head-layer gear (Pirate Hat, Wizard Hat) 1:1 ON the character's head.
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

    // Tiny vertical compensation for Robo-Pi's slightly lower dome (y=18 vs y=15)
    final charShiftY = characterIndex == 2 ? drawSize * 0.025 : 0.0;
    final src = Rect.fromLTWH(item.spriteIndex * _cell, 0, _cell, _cell);
    final dst = Rect.fromCenter(
      center: Offset(0, charShiftY - bobOffset),
      width: drawSize,
      height: drawSize,
    );

    canvas.drawImageRect(
      gearSheet,
      src,
      dst,
      Paint()..filterQuality = FilterQuality.none,
    );
  }
}
