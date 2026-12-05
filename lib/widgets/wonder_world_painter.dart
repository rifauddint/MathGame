import 'dart:math';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';

/// Sprite sheet indices in `assets/sprites/wonder_spritesheet.png` (320x64, 5x64).
class WonderSpriteIndex {
  static const int hero = 0;
  static const int slime = 1;
  static const int wonderFlower = 2;
  static const int treasureChest = 3;
  static const int coin = 4;
  static const double tileSize = 64.0;
}

/// Sprite sheet indices in `assets/sprites/props_spritesheet.png` (256x64, 4x64).
class WonderPropIndex {
  static const int bouncePad = 0;
  static const int crystalGate = 1;
  static const int islandTree = 2;
  static const int boosterRing = 3;
  static const double tileSize = 64.0;
}

/// 5 distinct visual biomes tied to stageNumber (Lv 1..5) so every level feels fresh!
class WonderBiomeTheme {
  const WonderBiomeTheme({
    required this.name,
    required this.skyColors,
    required this.sunColors,
    required this.cloudColor,
    required this.distantHillTint,
    required this.midHillTint,
    required this.showStars,
  });

  final String name;
  final List<Color> skyColors;
  final List<Color> sunColors;
  final Color cloudColor;
  final Color distantHillTint;
  final Color midHillTint;
  final bool showStars;

  static WonderBiomeTheme forStage(int stageNumber) {
    final idx = ((stageNumber - 1) % 5).abs();
    return _biomes[idx];
  }

  static const List<WonderBiomeTheme> _biomes = [
    // Lv 1: Pantai Cerah (Sunny Tropical)
    WonderBiomeTheme(
      name: 'Pantai Cerah',
      skyColors: [
        Color(0xFF0EA5E9),
        Color(0xFF38BDF8),
        Color(0xFFBAE6FD),
        Color(0xFFE0F2FE),
      ],
      sunColors: [Color(0xFFFEF08A), Color(0xFFFDE047)],
      cloudColor: Colors.white,
      distantHillTint: Color(0xFF93C5FD),
      midHillTint: Color(0xFF10B981),
      showStars: false,
    ),
    // Lv 2: Senja Emas (Golden Sunset)
    WonderBiomeTheme(
      name: 'Senja Emas',
      skyColors: [
        Color(0xFF7C2D12),
        Color(0xFFEA580C),
        Color(0xFFFB923C),
        Color(0xFFFDE68A),
      ],
      sunColors: [Color(0xFFFFFBEB), Color(0xFFF59E0B)],
      cloudColor: Color(0xFFFFEDD5),
      distantHillTint: Color(0xFFFDBA74),
      midHillTint: Color(0xFFD97706),
      showStars: false,
    ),
    // Lv 3: Langit Awan (Cloud Kingdom)
    WonderBiomeTheme(
      name: 'Langit Awan',
      skyColors: [
        Color(0xFF4F46E5),
        Color(0xFF818CF8),
        Color(0xFFC4B5FD),
        Color(0xFFE0E7FF),
      ],
      sunColors: [Color(0xFFFFFFFF), Color(0xFFA5B4FC)],
      cloudColor: Color(0xFFF5F3FF),
      distantHillTint: Color(0xFFA5B4FC),
      midHillTint: Color(0xFF6366F1),
      showStars: false,
    ),
    // Lv 4: Pulau Malam Berbintang (Starry Twilight)
    WonderBiomeTheme(
      name: 'Malam Berbintang',
      skyColors: [
        Color(0xFF0F172A),
        Color(0xFF1E1B4B),
        Color(0xFF312E81),
        Color(0xFF4338CA),
      ],
      sunColors: [Color(0xFFFEF9C3), Color(0xFF93C5FD)],
      cloudColor: Color(0xFFC7D2FE),
      distantHillTint: Color(0xFF3730A3),
      midHillTint: Color(0xFF1E3A8A),
      showStars: true,
    ),
    // Lv 5: Puncak Pelangi (Grand Finale)
    WonderBiomeTheme(
      name: 'Puncak Pelangi',
      skyColors: [
        Color(0xFF0F766E),
        Color(0xFF14B8A6),
        Color(0xFF67E8F9),
        Color(0xFFFEF08A),
      ],
      sunColors: [Color(0xFFFFFBEB), Color(0xFF34D399)],
      cloudColor: Color(0xFFECFDF5),
      distantHillTint: Color(0xFF5EEAD4),
      midHillTint: Color(0xFF059669),
      showStars: true,
    ),
  ];
}

/// Proper game animation state machine for the hero character.
enum HeroAnimState {
  idle, // Row 0 (4 frames)
  walk, // Row 1 (8 frames)
  jump, // Row 2 (4 frames)
  hurt, // Row 3 (4 frames)
}

class WonderAnswerBlock {
  WonderAnswerBlock({
    required this.zoneIndex,
    required this.optionIndex,
    required this.label,
    required this.worldX,
    required this.worldY,
    required this.isCorrect,
    this.width = 96,
    this.height = 66,
  });

  final int zoneIndex;
  final int optionIndex;
  final String label;
  final double worldX; // center X
  final double worldY; // center Y (height above ground = -worldY)
  final bool isCorrect;
  final double width;
  final double height;

  bool hit = false;
  bool solved = false;
  double bounceOffset = 0;
  double shakeTimer = 0;
}

class WonderCoin {
  WonderCoin({required this.worldX, required this.worldY});
  final double worldX;
  final double worldY; // height above ground (positive upward)
  bool collected = false;
}

class WonderSlime {
  WonderSlime({
    required this.minX,
    required this.maxX,
    required this.worldX,
    this.speed = 65,
  });

  final double minX;
  final double maxX;
  double worldX;
  double speed;
  bool squashed = false;
  double squashTimer = 0;
}

class WonderFlowerItem {
  WonderFlowerItem({required this.worldX, required this.worldY});
  final double worldX;
  final double worldY; // height above ground (positive upward)
  bool collected = false;
}

enum PlatformMoveType {
  staticLedge,
  horizontal,
  vertical,
  crumblingCloud,
}

/// One-way 2.5D floating platform (can jump through from below and land on top).
class WonderPlatform {
  WonderPlatform({
    required this.baseX,
    required this.baseY,
    required this.width,
    this.height = 22,
    this.moveType = PlatformMoveType.staticLedge,
    this.moveRange = 0,
    this.moveSpeed = 1.6,
    this.phase = 0,
  })  : worldX = baseX,
        worldY = baseY;

  final double baseX;
  final double baseY; // top surface height above ground
  final double width;
  final double height;
  final PlatformMoveType moveType;
  final double moveRange;
  final double moveSpeed;
  final double phase;

  double worldX;
  double worldY;
  double prevX = 0;
  double prevY = 0;

  // Crumbling cloud platform state
  bool crumbling = false;
  double crumbleTimer = 0;
  double respawnTimer = 0;

  bool get isSolid => respawnTimer <= 0;
  double get deltaX => worldX - prevX;
  double get deltaY => worldY - prevY;
}

/// Floating sky boost ring that launches the hero forward & upward!
class WonderBoostRing {
  WonderBoostRing({
    required this.worldX,
    required this.worldY,
    this.boostVx = 390,
    this.boostVy = 620,
  });

  final double worldX;
  final double worldY; // height above ground
  final double boostVx;
  final double boostVy;
  double cooldown = 0;
}

/// Background island scenery prop (palm trees, etc.) for lush world-building.
class WonderSceneryProp {
  const WonderSceneryProp({
    required this.worldX,
    required this.propIndex,
    this.scale = 1.0,
  });

  final double worldX;
  final int propIndex;
  final double scale;
}

/// Bouncy mushroom/spring pad that launches the hero upward.
class WonderBouncePad {
  WonderBouncePad({
    required this.worldX,
    this.worldY = 0,
    this.width = 56,
    this.launchVelocity = 860,
  });

  final double worldX;
  final double worldY; // base height above ground
  final double width;
  final double launchVelocity;
  double compressTimer = 0;
}

class WonderParticle {
  WonderParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.color,
    required this.size,
    required this.life,
  });

  double x;
  double y; // height above ground
  double vx;
  double vy;
  final Color color;
  final double size;
  double life;
  final double maxLife = 0.75;
}

class FloatingPopup {
  FloatingPopup({
    required this.x,
    required this.y,
    required this.text,
    required this.color,
    this.life = 1.0,
  });

  double x;
  double y; // height above ground
  final String text;
  final Color color;
  double life;
}

class WonderWorldPainter extends CustomPainter {
  WonderWorldPainter({
    required this.spriteSheet,
    required this.characterSheet,
    required this.explorerStateSheet,
    required this.groundTileset,
    required this.skyPlatformTileset,
    required this.propsSheet,
    required this.biome,
    required this.characterIndex,
    required this.heroAnimState,
    required this.animFrame,
    required this.isHurtFlashing,
    required this.cameraX,
    required this.heroX,
    required this.heroY,
    required this.heroVx,
    required this.heroVy,
    required this.facingRight,
    required this.heroSquashX,
    required this.heroSquashY,
    required this.time,
    required this.wonderMode,
    required this.wonderTimer,
    required this.primaryColor,
    required this.accentColor,
    required this.blocks,
    required this.platforms,
    required this.bouncePads,
    required this.boostRings,
    required this.sceneryProps,
    required this.coins,
    required this.slimes,
    required this.flowers,
    required this.particles,
    required this.popups,
    required this.gatePositions,
    required this.arenaStartXs,
    required this.openedGates,
    required this.goalX,
    required this.goalReached,
    this.shakeOffset = Offset.zero,
  });

  final ui.Image? spriteSheet;
  final ui.Image? characterSheet;
  final ui.Image? explorerStateSheet;
  final ui.Image? groundTileset;
  final ui.Image? skyPlatformTileset;
  final ui.Image? propsSheet;
  final WonderBiomeTheme biome;
  final int characterIndex;
  final HeroAnimState heroAnimState;
  final int animFrame;
  final bool isHurtFlashing;
  final double cameraX;
  final double heroX;
  final double heroY; // height above ground (>= 0)
  final double heroVx;
  final double heroVy;
  final bool facingRight;
  final double heroSquashX;
  final double heroSquashY;
  final double time;
  final bool wonderMode;
  final double wonderTimer;
  final Color primaryColor;
  final Color accentColor;
  final List<WonderAnswerBlock> blocks;
  final List<WonderPlatform> platforms;
  final List<WonderBouncePad> bouncePads;
  final List<WonderBoostRing> boostRings;
  final List<WonderSceneryProp> sceneryProps;
  final List<WonderCoin> coins;
  final List<WonderSlime> slimes;
  final List<WonderFlowerItem> flowers;
  final List<WonderParticle> particles;
  final List<FloatingPopup> popups;
  final List<double> gatePositions;
  final List<double> arenaStartXs;
  final Set<int> openedGates;
  final double goalX;
  final bool goalReached;
  final Offset shakeOffset;

  @override
  void paint(Canvas canvas, Size size) {
    final groundScreenY = size.height * 0.78;

    canvas.save();
    if (shakeOffset != Offset.zero) {
      canvas.translate(shakeOffset.dx, shakeOffset.dy);
    }

    // 1. Sky gradient (biome-themed, shifting into Wonder Aurora during Wonder Mode)
    _drawSky(canvas, size);

    // 2. Parallax Layer 1: Clouds & stars
    _drawCloudsAndStars(canvas, size, groundScreenY);

    // 3. Parallax Layer 2: Distant floating pastel 2.5D islands & mountains
    _drawDistantIslands(canvas, size, groundScreenY);

    // 4. Parallax Layer 3: Midground Mario-Wonder rounded hills & bushes
    _drawMidgroundHills(canvas, size, groundScreenY);

    // 4b. Background pixel-art island trees
    _drawSceneryProps(canvas, size, groundScreenY);

    // 5. Extruded 2.5D Ground Platform (PixelLab tilemap)
    _drawExtrudedGround(canvas, size, groundScreenY);

    // 5a. Dedicated Answer Arena floor carpet & signpost marker
    _drawAnswerArenaMarkers(canvas, size, groundScreenY);

    // 5b. Dynamic 2.5D Floating Platforms, Bounce Pads & Sky Boost Rings
    _drawPlatforms(canvas, size, groundScreenY);
    _drawBouncePads(canvas, size, groundScreenY);
    _drawBoostRings(canvas, size, groundScreenY);

    // 6. Pixel-art Crystal Zone Gates
    _drawGates(canvas, size, groundScreenY);

    // 7. 2.5D Question Answer Blocks
    _drawAnswerBlocks(canvas, size, groundScreenY);

    // 8. Collectible Coins
    _drawCoins(canvas, size, groundScreenY);

    // 9. Wonder Flowers
    _drawWonderFlowers(canvas, size, groundScreenY);

    // 10. Patrolling Slimes
    _drawSlimes(canvas, size, groundScreenY);

    // 11. Goal Pedestal & Treasure Chest
    _drawGoalChest(canvas, size, groundScreenY);

    // 12. Hero Explorer (with dynamic shadow & squash-and-stretch)
    _drawHero(canvas, size, groundScreenY);

    // 13. Sparkle Particles & Floating Score Popups
    _drawParticlesAndPopups(canvas, size, groundScreenY);

    canvas.restore();
  }

  void _drawSky(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final colors = wonderMode
        ? [
            const Color(0xFF311068),
            const Color(0xFF7C3AED),
            const Color(0xFFEC4899),
            const Color(0xFFFDE047),
          ]
        : biome.skyColors;
    final paint = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(0, size.height),
        colors,
        const [0.0, 0.35, 0.72, 1.0],
      );
    canvas.drawRect(rect, paint);

    // Subtle sun / moon / wonder halo
    final sunCenter = Offset(size.width * 0.85, size.height * 0.16);
    final sunPaint = Paint()
      ..shader = ui.Gradient.radial(
        sunCenter,
        wonderMode ? 120 : 84,
        wonderMode
            ? [
                const Color(0xFFFFF59D).withValues(alpha: 0.9),
                const Color(0xFFF472B6).withValues(alpha: 0.35),
                Colors.transparent,
              ]
            : [
                biome.sunColors[0].withValues(alpha: 0.95),
                biome.sunColors[1].withValues(alpha: 0.28),
                Colors.transparent,
              ],
        const [0.0, 0.5, 1.0],
      );
    canvas.drawCircle(sunCenter, wonderMode ? 120 : 84, sunPaint);
  }

  void _drawCloudsAndStars(Canvas canvas, Size size, double groundY) {
    if (wonderMode || biome.showStars) {
      // Twinkling Wonder / Starry Night stars
      final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.85);
      for (int i = 0; i < 26; i++) {
        final sx =
            ((i * 137.0 - cameraX * 0.12 + time * 14) % (size.width + 60)) - 30;
        final sy = 20.0 + (i * 53 % max(40, (groundY * 0.55).toInt()));
        final r = 1.8 + sin(time * 4.5 + i) * 1.2;
        canvas.drawCircle(Offset(sx, sy), r.clamp(0.8, 3.8), starPaint);
      }
    }

    // Fluffy stylized Wonder clouds
    final cloudPaint = Paint()
      ..color = wonderMode
          ? const Color(0xFFFCE7F3).withValues(alpha: 0.45)
          : biome.cloudColor.withValues(alpha: biome.showStars ? 0.28 : 0.86);
    final shadowPaint = Paint()
      ..color = wonderMode
          ? const Color(0xFFC084FC).withValues(alpha: 0.35)
          : biome.distantHillTint.withValues(alpha: biome.showStars ? 0.2 : 0.45);

    for (int i = 0; i < 6; i++) {
      final cx =
          ((i * 290.0 - cameraX * 0.18 + time * 10) % (size.width + 260)) - 130;
      final cy = 42.0 + (i % 3) * 34.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy + 8), width: 96, height: 24),
          const Radius.circular(14),
        ),
        shadowPaint,
      );
      canvas.drawCircle(Offset(cx - 22, cy), 18, cloudPaint);
      canvas.drawCircle(Offset(cx, cy - 8), 24, cloudPaint);
      canvas.drawCircle(Offset(cx + 24, cy), 17, cloudPaint);
    }
  }

  void _drawDistantIslands(Canvas canvas, Size size, double groundY) {
    final hillColor = wonderMode
        ? const Color(0xFF6D28D9).withValues(alpha: 0.55)
        : Color.lerp(primaryColor, biome.distantHillTint, 0.62)!
            .withValues(alpha: 0.78);
    final highlightColor = wonderMode
        ? const Color(0xFFA855F7).withValues(alpha: 0.45)
        : Colors.white.withValues(alpha: biome.showStars ? 0.12 : 0.28);

    const spacing = 340.0;
    final scrollX = cameraX * 0.28;
    final firstIdx = (scrollX / spacing).floor() - 1;
    final count = (size.width / spacing).ceil() + 3;

    for (int k = 0; k < count; k++) {
      final worldIdx = firstIdx + k;
      final baseX = worldIdx * spacing - scrollX;
      final h = 95.0 + (worldIdx.abs() % 3) * 26.0;
      final rect = Rect.fromLTWH(baseX, groundY - h, 240, h + 30);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(110)),
        Paint()..color = hillColor,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(baseX + 18, groundY - h + 12, 80, h * 0.45),
          const Radius.circular(40),
        ),
        Paint()..color = highlightColor,
      );
    }
  }

  void _drawMidgroundHills(Canvas canvas, Size size, double groundY) {
    final hillColor = wonderMode
        ? const Color(0xFF4C1D95).withValues(alpha: 0.72)
        : Color.lerp(primaryColor, biome.midHillTint, 0.55)!
            .withValues(alpha: 0.85);
    final dotColor = Colors.white.withValues(alpha: biome.showStars ? 0.12 : 0.22);

    const spacing = 220.0;
    final scrollX = cameraX * 0.52;
    final firstIdx = (scrollX / spacing).floor() - 1;
    final count = (size.width / spacing).ceil() + 3;

    for (int k = 0; k < count; k++) {
      final worldIdx = firstIdx + k;
      final baseX = worldIdx * spacing - scrollX;
      final h = 58.0 + ((worldIdx + 3).abs() % 3) * 20.0;
      final hillRect = Rect.fromLTWH(baseX, groundY - h, 170, h + 20);
      canvas.drawRRect(
        RRect.fromRectAndRadius(hillRect, const Radius.circular(76)),
        Paint()..color = hillColor,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(baseX + 55, groundY - h + 26),
          width: 16,
          height: 22,
        ),
        Paint()..color = dotColor,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(baseX + 95, groundY - h + 38),
          width: 12,
          height: 16,
        ),
        Paint()..color = dotColor,
      );
    }
  }

  void _drawSceneryProps(Canvas canvas, Size size, double groundY) {
    if (propsSheet == null) return;
    for (final prop in sceneryProps) {
      final sx = prop.worldX - cameraX;
      if (sx < -100 || sx > size.width + 100) continue;
      final drawH = 92.0 * prop.scale;
      _drawPropSprite(
        canvas,
        index: prop.propIndex,
        center: Offset(sx, groundY - drawH * 0.44),
        drawSize: drawH,
        scaleX: 1.0,
        scaleY: 1.0,
      );
    }
  }

  void _drawExtrudedGround(Canvas canvas, Size size, double groundY) {
    final gSheet = groundTileset;
    if (gSheet != null) {
      const tileW = 48.0;
      const topH = 33.0; // matches 32x22 cropped wang_12 aspect ratio
      const fillH = 48.0;
      final firstCol = (cameraX / tileW).floor() - 1;
      final cols = (size.width / tileW).ceil() + 3;

      final tilePaint = Paint()..filterQuality = FilterQuality.none;
      if (wonderMode) {
        tilePaint.colorFilter = const ColorFilter.mode(
          Color(0x559333EA),
          BlendMode.srcATop,
        );
      }

      // 1. Solid deep underground sandstone brick rows (wang_0 at col=0, row=0)
      const fillSrc = Rect.fromLTWH(0, 0, 32, 32);
      final startFillY = groundY + topH - 6.0;
      for (double y = startFillY; y < size.height + fillH; y += fillH) {
        for (int k = 0; k < cols; k++) {
          final x = (firstCol + k) * tileW - cameraX;
          canvas.drawImageRect(
            gSheet,
            fillSrc,
            Rect.fromLTWH(x, y, tileW + 0.5, fillH + 0.5),
            tilePaint,
          );
        }
      }

      // 2. Lush grass + flower top turf row (wang_12 at col=0, row=3, cropped at topPad=10)
      const topSrc = Rect.fromLTWH(0, 106, 32, 22);
      for (int k = 0; k < cols; k++) {
        final x = (firstCol + k) * tileW - cameraX;
        canvas.drawImageRect(
          gSheet,
          topSrc,
          Rect.fromLTWH(x, groundY - 4, tileW + 0.5, topH),
          tilePaint,
        );
      }
      return;
    }

    // Fallback procedural ground if tileset hasn't loaded yet
    const topDepth = 18.0;
    const lipHeight = 10.0;
    final topGrassRect = Rect.fromLTWH(0, groundY - topDepth, size.width, topDepth + 2);
    canvas.drawRect(
      topGrassRect,
      Paint()
        ..color = wonderMode ? const Color(0xFFC084FC) : const Color(0xFF22C55E),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, groundY, size.width, size.height - groundY),
      Paint()
        ..color = wonderMode ? const Color(0xFF3B0764) : const Color(0xFF92400E),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, groundY, size.width, lipHeight),
      Paint()
        ..color = wonderMode ? const Color(0xFFA855F7) : const Color(0xFF16A34A),
    );
  }

  void _drawAnswerArenaMarkers(Canvas canvas, Size size, double groundY) {
    for (int i = 0; i < arenaStartXs.length; i++) {
      final startX = arenaStartXs[i] - cameraX;
      final endX = (i < gatePositions.length ? gatePositions[i] : arenaStartXs[i] + 520) - cameraX;
      if (endX < -40 || startX > size.width + 40) continue;

      final solved = openedGates.contains(i);

      // Subtle glowing stage mat on top of the 2.5D grass so kids clearly see the Answer Arena
      final matRect = RRect.fromRectAndRadius(
        Rect.fromLTRB(startX - 10, groundY - 15, endX - 18, groundY - 1),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        matRect,
        Paint()
          ..color = (solved ? const Color(0xFF10B981) : const Color(0xFFF59E0B))
              .withValues(alpha: 0.28),
      );

      // Small cute signpost at arena entrance
      final postX = startX - 6;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(postX - 3, groundY - 48, 6, 36),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF92400E),
      );
      final signRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(postX, groundY - 54), width: 58, height: 22),
        const Radius.circular(8),
      );
      canvas.drawRRect(
        signRect,
        Paint()..color = solved ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
      );
      canvas.drawRRect(
        signRect,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: solved ? '✓ S${i + 1}' : 'SOAL ${i + 1}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(postX - tp.width / 2, groundY - 54 - tp.height / 2));
    }
  }

  void _drawPlatforms(Canvas canvas, Size size, double groundY) {
    for (final p in platforms) {
      if (!p.isSolid) continue; // Crumbling cloud currently poofed!
      final sx = p.worldX - cameraX;
      if (sx + p.width / 2 < -40 || sx - p.width / 2 > size.width + 40) {
        continue;
      }
      final wobbleX = p.crumbling ? sin(time * 52) * 3.5 : 0.0;
      final topY = groundY - p.worldY;
      final left = sx + wobbleX - p.width / 2;

      // Ground drop shadow under floating platform
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(sx, groundY - 5),
          width: p.width * 0.72,
          height: 10,
        ),
        Paint()..color = Colors.black.withValues(alpha: 0.14),
      );

      // Fluffy Crumbling Cloud Platform visual!
      if (p.moveType == PlatformMoveType.crumblingCloud) {
        final cloudAlpha = p.crumbling ? (0.55 + 0.45 * sin(time * 36).abs()) : 1.0;
        final basePaint = Paint()
          ..color = const Color(0xFFCBD5E1).withValues(alpha: 0.85 * cloudAlpha);
        final topPaint = Paint()
          ..color = (p.crumbling ? const Color(0xFFFEF08A) : Colors.white)
              .withValues(alpha: cloudAlpha);
        final outlinePaint = Paint()
          ..color = const Color(0xFF64748B).withValues(alpha: 0.65 * cloudAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;

        final puffRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(left, topY + 2, p.width, p.height),
          const Radius.circular(14),
        );
        canvas.drawRRect(puffRect.shift(const Offset(0, 4)), basePaint);
        canvas.drawRRect(puffRect, topPaint);
        canvas.drawCircle(Offset(left + 20, topY + 6), 13, topPaint);
        canvas.drawCircle(Offset(sx + wobbleX, topY + 3), 16, topPaint);
        canvas.drawCircle(Offset(left + p.width - 20, topY + 6), 13, topPaint);
        canvas.drawRRect(puffRect, outlinePaint);
        continue;
      }

      final isMoving = p.moveType == PlatformMoveType.horizontal ||
          p.moveType == PlatformMoveType.vertical;

      // Subtle motion rail indicator for moving platforms (clear visual affordance!)
      if (p.moveType == PlatformMoveType.horizontal && p.moveRange > 0) {
        final railStart = p.baseX - p.moveRange - cameraX;
        final railEnd = p.baseX + p.moveRange - cameraX;
        canvas.drawLine(
          Offset(railStart, topY + p.height * 0.5),
          Offset(railEnd, topY + p.height * 0.5),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.35)
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round,
        );
      } else if (p.moveType == PlatformMoveType.vertical && p.moveRange > 0) {
        final railTop = groundY - (p.baseY + p.moveRange);
        final railBottom = groundY - (p.baseY - p.moveRange);
        canvas.drawLine(
          Offset(sx, railTop),
          Offset(sx, railBottom),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.35)
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round,
        );
      }

      // PixelLab tilemap rendering for platforms (sky_platform for moving, island_ground for static ledges)
      final sheet = isMoving ? skyPlatformTileset : groundTileset;
      if (sheet != null) {
        final platHeight = p.height + 10.0;
        final platRRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(left, topY - 2, p.width, platHeight),
          const Radius.circular(10),
        );

        // Soft drop shadow behind platform
        canvas.drawRRect(
          platRRect.shift(const Offset(0, 4)),
          Paint()..color = Colors.black.withValues(alpha: 0.24),
        );

        final tilePaint = Paint()..filterQuality = FilterQuality.none;
        if (wonderMode) {
          tilePaint.colorFilter = const ColorFilter.mode(
            Color(0x44A855F7),
            BlendMode.srcATop,
          );
        }

        canvas.save();
        canvas.clipRRect(platRRect);

        const segW = 40.0;
        final topSrc = isMoving
            ? const Rect.fromLTWH(0, 112, 32, 16) // sky_platform wang_12 (topPad=16)
            : const Rect.fromLTWH(0, 106, 32, 22); // island_ground wang_12 (topPad=10)
        const bodySrc = Rect.fromLTWH(0, 0, 32, 32); // wang_0 solid stone/brick fill

        final topBandH = isMoving ? 18.0 : 22.0;
        for (double x = left; x < left + p.width; x += segW) {
          // Lower stone/brick body
          canvas.drawImageRect(
            sheet,
            bodySrc,
            Rect.fromLTWH(x, topY + topBandH - 4, segW + 0.5, platHeight),
            tilePaint,
          );
          // Crisp grass / glowing cyan crystal top surface
          canvas.drawImageRect(
            sheet,
            topSrc,
            Rect.fromLTWH(x, topY - 2, segW + 0.5, topBandH),
            tilePaint,
          );
        }
        canvas.restore();

        // Crisp dark outline around tiled platform for pixel-art clarity
        canvas.drawRRect(
          platRRect,
          Paint()
            ..color = isMoving
                ? const Color(0xFF0E7490).withValues(alpha: 0.85)
                : const Color(0xFF5C3A21).withValues(alpha: 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
        continue;
      }

      // Fallback procedural platform if tileset hasn't loaded yet
      final bodyColor = isMoving
          ? (wonderMode ? const Color(0xFF6D28D9) : const Color(0xFF0369A1))
          : (wonderMode ? const Color(0xFF581C87) : const Color(0xFF92400E));
      final topColor = isMoving
          ? (wonderMode ? const Color(0xFFF472B6) : const Color(0xFF38BDF8))
          : (wonderMode ? const Color(0xFFC084FC) : const Color(0xFF4ADE80));

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, topY + 6, p.width, p.height),
          const Radius.circular(11),
        ),
        Paint()..color = bodyColor,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, topY, p.width, p.height - 4),
          const Radius.circular(11),
        ),
        Paint()..color = topColor,
      );
    }
  }

  void _drawBouncePads(Canvas canvas, Size size, double groundY) {
    for (final pad in bouncePads) {
      final sx = pad.worldX - cameraX;
      if (sx < -60 || sx > size.width + 60) continue;
      final baseY = groundY - pad.worldY;
      final squash = pad.compressTimer > 0
          ? sin((pad.compressTimer / 0.28) * pi) * 0.34
          : 0.0;

      // Contact shadow on grass
      canvas.drawOval(
        Rect.fromCenter(center: Offset(sx, baseY + 1), width: 42, height: 9),
        Paint()..color = Colors.black.withValues(alpha: 0.24),
      );

      if (propsSheet != null) {
        final scaleX = 1.0 + squash * 0.35;
        final scaleY = 1.0 - squash * 0.42;
        const drawSize = 54.0;
        _drawPropSprite(
          canvas,
          index: WonderPropIndex.bouncePad,
          center: Offset(sx, baseY - drawSize * 0.44 * scaleY),
          drawSize: drawSize,
          scaleX: scaleX,
          scaleY: scaleY,
        );
        continue;
      }

      final capH = 18.0 * (1.0 - squash);
      final capW = pad.width * (1.0 + squash * 0.3);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(sx, baseY - 8), width: 22, height: 18),
          const Radius.circular(6),
        ),
        Paint()..color = const Color(0xFFFEF3C7),
      );
      final capRect = Rect.fromCenter(
        center: Offset(sx, baseY - 18 + squash * 6),
        width: capW,
        height: capH,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(capRect, const Radius.circular(12)),
        Paint()..color = const Color(0xFFE11D48),
      );
    }
  }

  void _drawBoostRings(Canvas canvas, Size size, double groundY) {
    for (final ring in boostRings) {
      final sx = ring.worldX - cameraX;
      if (sx < -60 || sx > size.width + 60) continue;
      final bob = sin(time * 4.5 + ring.worldX * 0.02) * 5.0;
      final sy = groundY - ring.worldY + bob;
      final pulse = ring.cooldown > 0 ? 1.22 : (1.0 + sin(time * 6) * 0.07);

      // Soft energy glow behind boost ring
      canvas.drawCircle(
        Offset(sx, sy),
        34,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(sx, sy),
            34,
            [
              const Color(0xFF38BDF8).withValues(alpha: 0.55),
              const Color(0xFFFDE047).withValues(alpha: 0.25),
              Colors.transparent,
            ],
            const [0.0, 0.55, 1.0],
          ),
      );

      if (propsSheet != null) {
        _drawPropSprite(
          canvas,
          index: WonderPropIndex.boosterRing,
          center: Offset(sx, sy),
          drawSize: 58,
          scaleX: pulse,
          scaleY: pulse,
        );
      } else {
        canvas.drawCircle(
          Offset(sx, sy),
          22,
          Paint()
            ..color = const Color(0xFFFDE047)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5,
        );
      }
    }
  }

  void _drawGates(Canvas canvas, Size size, double groundY) {
    for (int i = 0; i < gatePositions.length; i++) {
      final screenX = gatePositions[i] - cameraX;
      if (screenX < -60 || screenX > size.width + 60) continue;
      final isOpen = openedGates.contains(i);
      if (isOpen) {
        // Open crystal obelisk base glowing emerald
        if (propsSheet != null) {
          _drawPropSprite(
            canvas,
            index: WonderPropIndex.crystalGate,
            center: Offset(screenX, groundY - 22),
            drawSize: 48,
            scaleX: 1.0,
            scaleY: 0.45,
          );
        }
        continue;
      }

      if (propsSheet != null) {
        final pulse = 1.0 + 0.04 * sin(time * 6);
        // Stacked glowing pixel-art crystal obelisk pillar!
        _drawPropSprite(
          canvas,
          index: WonderPropIndex.crystalGate,
          center: Offset(screenX, groundY - 120),
          drawSize: 96,
          scaleX: pulse,
          scaleY: 1.15,
        );
        _drawPropSprite(
          canvas,
          index: WonderPropIndex.crystalGate,
          center: Offset(screenX, groundY - 46),
          drawSize: 96,
          scaleX: pulse,
          scaleY: 1.15,
        );
        continue;
      }

      // Fallback barrier
      final pulse = 0.75 + 0.25 * sin(time * 6);
      final barrierRect = Rect.fromLTWH(screenX - 10, groundY - 190, 20, 186);
      canvas.drawRRect(
        RRect.fromRectAndRadius(barrierRect, const Radius.circular(10)),
        Paint()..color = primaryColor.withValues(alpha: 0.9 * pulse),
      );
    }
  }

  void _drawPropSprite(
    Canvas canvas, {
    required int index,
    required Offset center,
    required double drawSize,
    required double scaleX,
    required double scaleY,
  }) {
    final sheet = propsSheet;
    if (sheet == null) return;
    final src = Rect.fromLTWH(
      index * WonderPropIndex.tileSize,
      0,
      WonderPropIndex.tileSize,
      WonderPropIndex.tileSize,
    );
    final dst = Rect.fromCenter(
      center: Offset.zero,
      width: drawSize,
      height: drawSize,
    );
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scaleX, scaleY);
    canvas.drawImageRect(
      sheet,
      src,
      dst,
      Paint()..filterQuality = FilterQuality.none,
    );
    canvas.restore();
  }

  void _drawAnswerBlocks(Canvas canvas, Size size, double groundY) {
    for (final block in blocks) {
      final sx = block.worldX - cameraX;
      if (sx < -120 || sx > size.width + 120) continue;

      final wonderBob = wonderMode ? sin(time * 6 + block.optionIndex) * 5.0 : 0.0;
      final shakeX = block.shakeTimer > 0
          ? sin(block.shakeTimer * 48) * 6.0 * (block.shakeTimer / 0.35)
          : 0.0;
      final sy = groundY - block.worldY - block.bounceOffset + wonderBob;

      final w = block.width;
      final h = block.height;
      const extrudeY = 9.0;
      const radius = Radius.circular(16);

      // Ground shadow under floating block
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(sx + shakeX, groundY - 6),
          width: w * 0.78,
          height: 12,
        ),
        Paint()..color = Colors.black.withValues(alpha: 0.16),
      );

      // Colors based on state
      Color frontTop;
      Color frontBottom;
      Color extrudeColor;
      Color borderColor;
      if (block.solved) {
        frontTop = const Color(0xFF34D399);
        frontBottom = const Color(0xFF059669);
        extrudeColor = const Color(0xFF047857);
        borderColor = const Color(0xFFA7F3D0);
      } else if (block.hit && !block.isCorrect) {
        frontTop = const Color(0xFFCBD5E1);
        frontBottom = const Color(0xFF94A3B8);
        extrudeColor = const Color(0xFF64748B);
        borderColor = const Color(0xFFE2E8F0);
      } else {
        frontTop = wonderMode ? const Color(0xFFFDE047) : const Color(0xFFFCD34D);
        frontBottom = wonderMode ? const Color(0xFFF97316) : const Color(0xFFF59E0B);
        extrudeColor = wonderMode ? const Color(0xFFC2410C) : const Color(0xFFB45309);
        borderColor = const Color(0xFFFEF9C3);
      }

      final left = sx + shakeX - w / 2;
      final top = sy - h / 2;

      // 1. Clean 3D Extruded Rounded Base (zero jagged corner gaps!)
      final baseRRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top + extrudeY, w, h),
        radius,
      );
      canvas.drawRRect(baseRRect, Paint()..color = extrudeColor);

      // Subtle bottom drop shadow on the tile itself
      canvas.drawRRect(
        baseRRect,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );

      // 2. Main Front Rounded Face
      final frontRect = Rect.fromLTWH(left, top, w, h);
      final frontRRect = RRect.fromRectAndRadius(frontRect, radius);
      canvas.drawRRect(
        frontRRect,
        Paint()
          ..shader = ui.Gradient.linear(
            frontRect.topCenter,
            frontRect.bottomCenter,
            [frontTop, frontBottom],
          ),
      );

      // 3. Glossy top highlight band (tactile 3D cushion look)
      final glossRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 6, top + 4, w - 12, h * 0.28),
        const Radius.circular(10),
      );
      canvas.drawRRect(
        glossRect,
        Paint()..color = Colors.white.withValues(alpha: 0.28),
      );

      // 4. Clean rounded border
      canvas.drawRRect(
        frontRRect,
        Paint()
          ..color = borderColor.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );

      // 5. Corner rivets
      final rivetPaint = Paint()..color = extrudeColor.withValues(alpha: 0.55);
      for (final off in [
        Offset(left + 10, top + 10),
        Offset(left + w - 10, top + 10),
        Offset(left + 10, top + h - 10),
        Offset(left + w - 10, top + h - 10),
      ]) {
        canvas.drawCircle(off, 2.3, rivetPaint);
      }

      // Answer text on the block face
      final fontSize = block.label.length > 9
          ? 12.0
          : block.label.length > 6
              ? 14.0
              : 17.0;
      final tp = TextPainter(
        text: TextSpan(
          text: block.solved ? '✓ ${block.label}' : block.label,
          style: TextStyle(
            color: block.hit && !block.isCorrect
                ? const Color(0xFF475569)
                : Colors.white,
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            shadows: const [
              Shadow(color: Colors.black38, offset: Offset(0, 1.5), blurRadius: 2),
            ],
          ),
        ),
        textAlign: TextAlign.center,
        maxLines: 2,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: w - 14);
      tp.paint(
        canvas,
        Offset(sx + shakeX - tp.width / 2, sy - tp.height / 2),
      );
    }
  }

  void _drawCoins(Canvas canvas, Size size, double groundY) {
    for (int i = 0; i < coins.length; i++) {
      final c = coins[i];
      if (c.collected) continue;
      final sx = c.worldX - cameraX;
      if (sx < -40 || sx > size.width + 40) continue;

      final bob = sin(time * 5 + i * 0.9) * 5.0;
      final sy = groundY - c.worldY + bob;
      final spinX = (0.35 + 0.65 * cos(time * 4.5 + i).abs()).clamp(0.25, 1.0);

      _drawSprite(
        canvas,
        index: WonderSpriteIndex.coin,
        center: Offset(sx, sy),
        drawSize: 38,
        scaleX: spinX,
        scaleY: 1.0,
        fallbackColor: const Color(0xFFFACC15),
      );
    }
  }

  void _drawWonderFlowers(Canvas canvas, Size size, double groundY) {
    for (final f in flowers) {
      if (f.collected) continue;
      final sx = f.worldX - cameraX;
      if (sx < -60 || sx > size.width + 60) continue;

      final bob = sin(time * 4) * 7.0;
      final sy = groundY - f.worldY + bob;

      // Glowing rainbow aura behind the Wonder Flower
      final auraPaint = Paint()
        ..shader = ui.Gradient.radial(
          Offset(sx, sy),
          38,
          [
            const Color(0xFFFDE047).withValues(alpha: 0.7),
            const Color(0xFFEC4899).withValues(alpha: 0.3),
            Colors.transparent,
          ],
          const [0.0, 0.55, 1.0],
        );
      canvas.drawCircle(Offset(sx, sy), 38, auraPaint);

      _drawSprite(
        canvas,
        index: WonderSpriteIndex.wonderFlower,
        center: Offset(sx, sy),
        drawSize: 54,
        scaleX: 1.0 + sin(time * 6) * 0.08,
        scaleY: 1.0 - sin(time * 6) * 0.08,
        fallbackColor: const Color(0xFFEC4899),
      );
    }
  }

  void _drawSlimes(Canvas canvas, Size size, double groundY) {
    for (final s in slimes) {
      if (s.squashed && s.squashTimer <= 0) continue;
      final sx = s.worldX - cameraX;
      if (sx < -60 || sx > size.width + 60) continue;

      final hop = s.squashed ? 0.0 : (sin(time * 7 + s.minX) * 6.0).abs();
      final sy = groundY - 26 - hop;

      // Ground shadow
      canvas.drawOval(
        Rect.fromCenter(center: Offset(sx, groundY - 5), width: 38, height: 10),
        Paint()..color = Colors.black.withValues(alpha: 0.22),
      );

      // Slime sprite naturally faces LEFT, so flip horizontally when moving RIGHT (speed >= 0)
      final scaleX = s.squashed ? 1.45 : (s.speed >= 0 ? -1.0 : 1.0);
      final scaleY = s.squashed ? 0.35 : (1.0 + sin(time * 7) * 0.07);

      _drawSprite(
        canvas,
        index: WonderSpriteIndex.slime,
        center: Offset(sx, s.squashed ? groundY - 14 : sy),
        drawSize: 52,
        scaleX: scaleX,
        scaleY: scaleY,
        fallbackColor: const Color(0xFF10B981),
      );
    }
  }

  void _drawGoalChest(Canvas canvas, Size size, double groundY) {
    final sx = goalX - cameraX;
    if (sx < -100 || sx > size.width + 100) return;

    // 2.5D Golden Pedestal
    final pedRect = Rect.fromCenter(center: Offset(sx, groundY - 12), width: 88, height: 18);
    canvas.drawRRect(
      RRect.fromRectAndRadius(pedRect, const Radius.circular(8)),
      Paint()..color = const Color(0xFFF59E0B),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(sx, groundY - 19), width: 80, height: 8),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFFFDE047),
    );

    // Glow
    canvas.drawCircle(
      Offset(sx, groundY - 54),
      46,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(sx, groundY - 54),
          46,
          [
            const Color(0xFFFDE047).withValues(alpha: 0.6),
            Colors.transparent,
          ],
        ),
    );

    final bounce = goalReached ? sin(time * 12).abs() * 14.0 : sin(time * 3) * 3.0;
    _drawSprite(
      canvas,
      index: WonderSpriteIndex.treasureChest,
      center: Offset(sx, groundY - 52 - bounce),
      drawSize: 76,
      scaleX: 1.0,
      scaleY: 1.0,
      fallbackColor: const Color(0xFFF59E0B),
    );
  }

  void _drawHero(Canvas canvas, Size size, double groundY) {
    final sx = heroX - cameraX;
    const drawSize = 86.0;
    // All 3 unified 92x92 mannequin sheets share the exact same ~13px boot padding
    const bottomPadFraction = 13.0 / 92.0;

    // Surface directly beneath hero's feet (platform top or ground)
    double surfaceBelowY = 0.0;
    for (final p in platforms) {
      if (!p.isSolid) continue;
      if ((heroX - p.worldX).abs() <= p.width * 0.5 + 10 &&
          p.worldY <= heroY + 4 &&
          p.worldY > surfaceBelowY) {
        surfaceBelowY = p.worldY;
      }
    }

    // Feet screen Y (slightly inset 2px onto the 2.5D top plane for grounded contact)
    final feetScreenY = groundY - heroY + 2.0;
    final shadowSurfaceY = groundY - surfaceBelowY + 2.0;
    final heightAboveSurface = (heroY - surfaceBelowY).clamp(0.0, 260.0);

    // Center Y adjusted for sprite bottom padding so boots touch feetScreenY with 0px gap
    const bootOffsetFromCenter = drawSize * (0.5 - bottomPadFraction);
    final sy = feetScreenY - bootOffsetFromCenter;

    // Surface-aware contact shadow (sits on the platform when standing on a platform!)
    final shadowFactor = (1.0 - (heightAboveSurface / 220.0)).clamp(0.28, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(sx, shadowSurfaceY),
        width: 40 * shadowFactor,
        height: 9 * shadowFactor,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.30 * shadowFactor),
    );

    // Wonder aura around hero when Wonder Mode active
    if (wonderMode) {
      canvas.drawCircle(
        Offset(sx, sy),
        42,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(sx, sy),
            42,
            [
              const Color(0xFFFDE047).withValues(alpha: 0.55),
              const Color(0xFFEC4899).withValues(alpha: 0.2),
              Colors.transparent,
            ],
            const [0.0, 0.55, 1.0],
          ),
      );
    }

    final dirSign = facingRight ? 1.0 : -1.0;
    final tilt = heroAnimState == HeroAnimState.hurt
        ? -0.14 * dirSign
        : (heroAnimState == HeroAnimState.jump
            ? (heroVy > 0 ? -0.06 * dirSign : 0.06 * dirSign)
            : 0.0);

    canvas.save();
    canvas.translate(sx, sy);
    canvas.rotate(tilt);
    _drawCharacterFrame(
      canvas,
      state: heroAnimState,
      frameIndex: animFrame,
      drawSize: drawSize,
      scaleX: dirSign * heroSquashX,
      scaleY: heroSquashY,
      hurtFlash: isHurtFlashing,
    );
    canvas.restore();
  }

  void _drawCharacterFrame(
    Canvas canvas, {
    required HeroAnimState state,
    required int frameIndex,
    required double drawSize,
    required double scaleX,
    required double scaleY,
    required bool hurtFlash,
  }) {
    final paint = Paint()..filterQuality = FilterQuality.none;
    if (hurtFlash) {
      paint.colorFilter = const ColorFilter.mode(
        Color(0xAAEF4444),
        BlendMode.srcATop,
      );
    }

    // Unified 4-state humanoid sprite sheet (92x92 cells, 8x4) for all 3 characters!
    final sheet = explorerStateSheet;
    if (sheet != null) {
      const cell = 92.0;
      final stateRow = switch (state) {
        HeroAnimState.idle => 0,
        HeroAnimState.walk => 1,
        HeroAnimState.jump => 2,
        HeroAnimState.hurt => 3,
      };
      final maxFrames = state == HeroAnimState.walk ? 8 : 4;
      final col = frameIndex % maxFrames;
      final src = Rect.fromLTWH(col * cell, stateRow * cell, cell, cell);
      final dst = Rect.fromCenter(
        center: Offset.zero,
        width: drawSize,
        height: drawSize,
      );
      canvas.save();
      canvas.scale(scaleX, scaleY);
      canvas.drawImageRect(sheet, src, dst, paint);
      canvas.restore();
      return;
    }

    _drawSprite(
      canvas,
      index: WonderSpriteIndex.hero,
      center: Offset.zero,
      drawSize: drawSize,
      scaleX: scaleX,
      scaleY: scaleY,
      fallbackColor: const Color(0xFF0D9488),
    );
  }

  void _drawParticlesAndPopups(Canvas canvas, Size size, double groundY) {
    for (final p in particles) {
      final sx = p.x - cameraX;
      final sy = groundY - p.y;
      final alpha = (p.life / p.maxLife).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(sx, sy),
        p.size * alpha,
        Paint()..color = p.color.withValues(alpha: alpha),
      );
    }

    for (final pop in popups) {
      final sx = pop.x - cameraX;
      final sy = groundY - pop.y;
      final alpha = pop.life.clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: pop.text,
          style: TextStyle(
            color: pop.color.withValues(alpha: alpha),
            fontSize: 16,
            fontWeight: FontWeight.w900,
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: 0.45 * alpha),
                offset: const Offset(0, 1.5),
                blurRadius: 3,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(sx - tp.width / 2, sy - tp.height / 2));
    }
  }

  void _drawSprite(
    Canvas canvas, {
    required int index,
    required Offset center,
    required double drawSize,
    required double scaleX,
    required double scaleY,
    required Color fallbackColor,
  }) {
    final sheet = spriteSheet;
    if (sheet == null) {
      canvas.drawCircle(center, drawSize * 0.35, Paint()..color = fallbackColor);
      return;
    }

    final src = Rect.fromLTWH(
      index * WonderSpriteIndex.tileSize,
      0,
      WonderSpriteIndex.tileSize,
      WonderSpriteIndex.tileSize,
    );
    final dst = Rect.fromCenter(
      center: Offset.zero,
      width: drawSize,
      height: drawSize,
    );

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scaleX, scaleY);
    canvas.drawImageRect(
      sheet,
      src,
      dst,
      Paint()..filterQuality = FilterQuality.none, // Crisp pixel art!
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant WonderWorldPainter oldDelegate) => true;
}
