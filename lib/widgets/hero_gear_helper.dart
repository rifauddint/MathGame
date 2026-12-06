import 'dart:math';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import '../models/shop_catalog.dart';

/// 1:1 Modular Paperdoll Gear Renderer powered by Official PixelLab Character
/// Equipment layers (`assets/sprites/hero_gear_spritesheet.png`, 368x92, 4x92)
/// PLUS per-frame exact head & torso pixel tracking across idle/walk/jump/hurt!
class HeroGearRenderer {
  static const double _cell = 92.0;
  static const double _refTop = 14.0;
  static const double _refCx = 46.0;

  // Measured (headTopY, headCenterX) per state row (0=idle, 1=walk, 2=jump, 3=hurt)
  // for each of the 3 characters (0=Bima, 1=Lina, 2=Robo-Pi).
  static (double dx, double dy) _frameDelta({
    required int characterIndex,
    required int stateRow,
    required int frameIndex,
  }) {
    final row = stateRow.clamp(0, 3);
    final f4 = frameIndex % 4;
    final f8 = frameIndex % 8;

    final (double top, double cx) = switch (characterIndex) {
      // Bima (0): clean 8-frame east-facing looping walk cycle!
      0 => switch (row) {
          0 => (14.0, 46.0),
          1 => const [
              (17.0, 46.0),
              (19.0, 46.0),
              (20.0, 46.0),
              (19.0, 47.0),
              (17.0, 47.0),
              (17.0, 47.0),
              (18.0, 47.0),
              (19.0, 47.0),
            ][f8],
          2 => const [(14.0, 46.0), (16.0, 48.0), (18.0, 48.0), (11.0, 47.0)][f4],
          _ => const [(14.0, 46.0), (14.0, 48.0), (16.0, 51.0), (21.0, 56.0)][f4],
        },
      // Lina (1)
      1 => switch (row) {
          0 => const [(14.0, 45.0), (14.0, 44.0), (14.0, 46.0), (17.0, 46.0)][f4],
          1 => const [
              (14.0, 45.0),
              (14.0, 45.0),
              (16.0, 46.0),
              (15.0, 46.0),
              (14.0, 46.0),
              (14.0, 46.0),
              (15.0, 46.0),
              (15.0, 46.0),
            ][f8],
          2 => const [(14.0, 45.0), (16.0, 45.0), (17.0, 45.0), (12.0, 45.0)][f4],
          _ => const [(14.0, 45.0), (15.0, 47.0), (16.0, 48.0), (22.0, 53.0)][f4],
        },
      // Robo-Pi (2)
      _ => switch (row) {
          0 => const [(18.0, 46.0), (18.0, 48.0), (17.0, 48.0), (16.0, 46.0)][f4],
          1 => const [
              (18.0, 46.0),
              (17.0, 46.0),
              (20.0, 46.0),
              (20.0, 48.0),
              (19.0, 48.0),
              (18.0, 48.0),
              (17.0, 48.0),
              (19.0, 47.0),
            ][f8],
          2 => const [(18.0, 46.0), (22.0, 48.0), (20.0, 46.0), (13.0, 48.0)][f4],
          _ => const [(18.0, 46.0), (19.0, 46.0), (19.0, 46.0), (21.0, 48.0)][f4],
        },
    };

    return ((cx - _refCx) / _cell, (top - _refTop) / _cell);
  }

  /// Draw back-layer gear (Jetpack, Crystal Wings) BEHIND the character sprite.
  static void drawBackGear(
    Canvas canvas, {
    required ui.Image? gearSheet,
    required String equippedGearId,
    required double drawSize,
    required double time,
    int characterIndex = 0,
    int stateRow = 0,
    int frameIndex = 0,
    bool isJumping = false,
  }) {
    if (gearSheet == null) return;
    final item = ShopCatalog.byId(equippedGearId);
    if (item == null || item.category != ShopCategory.gear || item.isHeadGear) {
      return;
    }

    final (ndx, ndy) = _frameDelta(
      characterIndex: characterIndex,
      stateRow: stateRow,
      frameIndex: frameIndex,
    );
    final ox = ndx * drawSize * 0.7;
    final oy = ndy * drawSize * 0.85;

    final src = Rect.fromLTWH(item.spriteIndex * _cell, 0, _cell, _cell);
    final dst = Rect.fromCenter(
      center: Offset(ox, oy),
      width: drawSize,
      height: drawSize,
    );

    if (item.id == 'gear_jetpack' && isJumping) {
      final flameH = drawSize * (0.10 + 0.04 * sin(time * 36).abs());
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(ox - drawSize * 0.14, oy + drawSize * 0.17),
          width: drawSize * 0.10,
          height: flameH,
        ),
        Paint()..color = const Color(0xFFFDE047),
      );
    }

    if (item.id == 'gear_crystal_wings') {
      final flap = sin(time * (isJumping ? 16.0 : 7.5)) * 0.045;
      canvas.save();
      canvas.translate(ox, oy);
      canvas.rotate(flap);
      canvas.drawImageRect(
        gearSheet,
        src,
        Rect.fromCenter(center: Offset.zero, width: drawSize, height: drawSize),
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

  /// Draw head-layer gear (Pirate Hat, Wizard Hat) scaled slightly fuller and
  /// seated deeper over the crown so it cleanly covers the hair on every frame!
  static void drawHeadGear(
    Canvas canvas, {
    required ui.Image? gearSheet,
    required String equippedGearId,
    required double drawSize,
    required int characterIndex,
    int stateRow = 0,
    int frameIndex = 0,
  }) {
    if (gearSheet == null) return;
    final item = ShopCatalog.byId(equippedGearId);
    if (item == null || item.category != ShopCategory.gear || !item.isHeadGear) {
      return;
    }

    final (ndx, ndy) = _frameDelta(
      characterIndex: characterIndex,
      stateRow: stateRow,
      frameIndex: frameIndex,
    );

    // Seat hats fuller (1.22x / 1.18x) and lifted right over the crown of the hair
    // so zero hair pokes out above the hat and eyes stay completely clear!
    final hatScale = item.id == 'gear_wizard_hat' ? 1.24 : 1.18;
    final extraDrop = item.id == 'gear_wizard_hat' ? -0.026 : -0.032;
    final extraBack = 0.014;
    final headAnchorY = -0.30 * drawSize;

    final src = Rect.fromLTWH(item.spriteIndex * _cell, 0, _cell, _cell);
    canvas.save();
    canvas.translate(
      (ndx + extraBack) * drawSize,
      (ndy + extraDrop) * drawSize + headAnchorY,
    );
    canvas.scale(hatScale, hatScale);
    canvas.translate(0, -headAnchorY);
    canvas.drawImageRect(
      gearSheet,
      src,
      Rect.fromCenter(center: Offset.zero, width: drawSize, height: drawSize),
      Paint()..filterQuality = FilterQuality.none,
    );
    canvas.restore();
  }
}
