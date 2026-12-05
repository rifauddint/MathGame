import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Singleton loader & cache for PixelLab spritesheets.
/// Uses only 3 compact PNG files:
/// - explorer_south.png (idle explorer)
/// - explorer_walk_sheet.png (8-frame east walk strip; mirrored in code for west)
/// - props_sheet.png (3-column isometric prop strip: chest, pine tree, cyan crystal)
class GameSprites extends ChangeNotifier {
  GameSprites._();
  static final GameSprites instance = GameSprites._();

  ui.Image? explorerSouth;
  ui.Image? explorerWalkSheet;
  ui.Image? propsSheet;

  bool _loading = false;
  bool get isReady =>
      explorerSouth != null && explorerWalkSheet != null && propsSheet != null;

  Future<void> load() async {
    if (_loading || isReady) return;
    _loading = true;
    try {
      final results = await Future.wait([
        _loadImage('assets/sprites/explorer_south.png'),
        _loadImage('assets/sprites/explorer_walk_sheet.png'),
        _loadImage('assets/sprites/props_sheet.png'),
      ]);
      explorerSouth = results[0];
      explorerWalkSheet = results[1];
      propsSheet = results[2];
      notifyListeners();
    } catch (_) {
      // Gracefully fall back to procedural 3D painter if assets are unavailable.
    } finally {
      _loading = false;
    }
  }

  Future<ui.Image> _loadImage(String assetPath) async {
    final data = await rootBundle.load(assetPath);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  /// Draws one prop from `props_sheet.png` (index: 0=chest, 1=tree, 2=crystal).
  void drawProp(Canvas canvas, int propIndex, Rect dst) {
    final sheet = propsSheet;
    if (sheet == null) return;
    final tileW = sheet.width / 3.0;
    final src = Rect.fromLTWH(propIndex * tileW, 0, tileW, sheet.height.toDouble());
    canvas.drawImageRect(
      sheet,
      src,
      dst,
      Paint()..filterQuality = FilterQuality.none,
    );
  }

  /// Draws the PixelLab Explorer sprite with automatic horizontal mirroring
  /// when [facingRight] is false (zero extra API generations!).
  void drawExplorer({
    required Canvas canvas,
    required Offset groundPosition,
    required double jumpHeight,
    required double walkPhase,
    required double idlePhase,
    required bool facingRight,
    required bool isMoving,
    double size = 64.0,
  }) {
    final sheet = explorerWalkSheet;
    final south = explorerSouth;
    if (sheet == null || south == null) return;

    // Dynamic ground contact shadow
    final shadowScale = (1.0 - (jumpHeight / 90.0)).clamp(0.45, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: groundPosition.translate(0, 2),
        width: size * 0.42 * shadowScale,
        height: size * 0.15 * shadowScale,
      ),
      Paint()
        ..color = const Color(0xFF0F172A).withValues(alpha: 0.34 * shadowScale),
    );

    canvas.save();
    canvas.translate(groundPosition.dx, groundPosition.dy - jumpHeight);
    if (isMoving && !facingRight) {
      canvas.scale(-1.0, 1.0);
    }

    final dst = Rect.fromLTWH(-size / 2, -size * 0.88, size, size);
    final paint = Paint()..filterQuality = FilterQuality.none;

    if (isMoving) {
      const frameCount = 8;
      final frameIdx = ((walkPhase * 16).floor()) % frameCount;
      final fw = sheet.width / frameCount;
      final src = Rect.fromLTWH(frameIdx * fw, 0, fw, sheet.height.toDouble());
      canvas.drawImageRect(sheet, src, dst, paint);
    } else {
      final src = Rect.fromLTWH(
        0,
        0,
        south.width.toDouble(),
        south.height.toDouble(),
      );
      canvas.drawImageRect(south, src, dst, paint);
    }

    canvas.restore();
  }
}
