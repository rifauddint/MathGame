import 'dart:math';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import '../models/shop_catalog.dart';
import 'hero_gear_helper.dart';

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

/// Sprite sheet indices in `assets/sprites/enemies_spritesheet.png` (192x64, 3x64).
class WonderEnemySpriteIndex {
  static const int crab = 0;
  static const int cloudBird = 1;
  static const int guardianBoss = 2;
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
  double worldX;
  double worldY; // height above ground (positive upward)
  bool collected = false;
}

enum WonderEnemyType {
  slime,
  crab,
  cloudBird,
}

class WonderSlime {
  WonderSlime({
    required this.minX,
    required this.maxX,
    required this.worldX,
    this.speed = 65,
    this.type = WonderEnemyType.slime,
    this.baseY = 0,
  });

  final double minX;
  final double maxX;
  final WonderEnemyType type;
  final double baseY; // 0 for ground enemies, >0 for flying cloudBird
  double worldX;
  double speed;
  bool squashed = false;
  double squashTimer = 0;

  double currentY(double time) {
    if (type == WonderEnemyType.cloudBird) {
      return baseY + sin(time * 3.4 + minX * 0.02) * 20.0;
    }
    return 0;
  }
}

class WonderFlowerItem {
  WonderFlowerItem({required this.worldX, required this.worldY});
  double worldX;
  double worldY; // height above ground (positive upward)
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

/// Open water/sky chasm in the main ground (Lv 2..5 parkour only, never in Answer Arena).
class WonderWaterGap {
  const WonderWaterGap({
    required this.startX,
    required this.endX,
  });

  final double startX;
  final double endX;

  double get width => endX - startX;
  bool containsX(double x, {double margin = 12.0}) =>
      x > startX + margin && x < endX - margin;
}

/// Crystal/cactus ground or platform hazard that bounces the hero back with hurt feedback.
class WonderSpike {
  const WonderSpike({
    required this.worldX,
    this.worldY = 0,
    this.width = 42,
  });

  final double worldX;
  final double worldY; // height above ground
  final double width;
}

/// 3 surprise Wonder Flower modes (Mario Wonder style!).
enum WonderEffectType { moonGravity, coinRain, megaHero }

/// 3 Secret Big Crystal Coins hidden per stage (like Super Mario Wonder's 3 Purple 10-Flower Coins!).
class WonderCrystalCoin {
  WonderCrystalCoin({
    required this.index,
    required this.worldX,
    required this.worldY,
    this.collected = false,
  });

  final int index;
  final double worldX;
  final double worldY;
  bool collected;
}

/// 3 distinct Stage 5 Island Bosses (selected per topic/island!).
enum BossArchetype { crystalGuardian, giantCrabKing, skyCloudDragon }

/// Interactive Stage 5 Boss state machine phases.
enum BossPhase { waiting, patrol, telegraph, slam, stunned, defeated }

/// Energy orb fired by Guardian Pulau Boss in Stage 5.
class WonderBossProjectile {
  WonderBossProjectile({
    required this.x,
    required this.y,
    required this.vx,
    this.vy = 0,
    this.radius = 15,
  });

  double x;
  double y; // height above ground
  double vx;
  double vy;
  final double radius;
}

/// Glowing Star Cannon pickup in the Boss Arena: collecting it blasts the Boss!
class WonderBossStar {
  WonderBossStar({
    required this.x,
    required this.y,
    this.collected = false,
  });

  final double x;
  final double y;
  bool collected;
}

enum ParticleShape { circle, star, diamond }

class WonderParticle {
  WonderParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.color,
    required this.size,
    required this.life,
    this.shape = ParticleShape.circle,
    this.rotation = 0,
  });

  double x;
  double y; // height above ground
  double vx;
  double vy;
  final Color color;
  final double size;
  double life;
  final double maxLife = 0.75;
  final ParticleShape shape;
  double rotation;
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
    super.repaint,
    required this.spriteSheet,
    required this.characterSheet,
    required this.explorerStateSheet,
    required this.groundTileset,
    required this.skyPlatformTileset,
    required this.propsSheet,
    required this.skyBg,
    required this.gateArchImg,
    required this.grassTreeImg,
    required this.cloudPlatformImg,
    this.enemiesSheet,
    this.heroGearSheet,
    this.petsSheet,
    this.equippedTrailId = 'none',
    this.equippedGearId = 'none',
    this.equippedPetId = 'none',
    this.petX = 0,
    this.petY = 0,
    this.shieldActive = false,
    this.parachuteActive = false,
    this.magnetActive = false,
    this.dashActive = false,
    this.megaHeroActive = false,
    this.heroTrailHistory = const [],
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
    this.waterGaps = const [],
    this.spikes = const [],
    required this.sceneryProps,
    required this.coins,
    this.crystalCoins = const [],
    required this.slimes,
    required this.flowers,
    required this.particles,
    required this.popups,
    required this.gatePositions,
    required this.arenaStartXs,
    required this.openedGates,
    required this.gateOpenProgress,
    required this.activeZoneIndex,
    required this.goalX,
    required this.goalReached,
    this.hasBoss = false,
    this.bossArchetype = BossArchetype.crystalGuardian,
    this.bossHp = 0,
    this.bossMaxHp = 3,
    this.bossX = 0,
    this.bossY = 0,
    this.bossFacingLeft = true,
    this.bossPhase = BossPhase.waiting,
    this.bossHitFlash = false,
    this.bossProjectiles = const [],
    this.bossStars = const [],
    this.shakeOffset = Offset.zero,
  });

  final ui.Image? spriteSheet;
  final ui.Image? characterSheet;
  final ui.Image? explorerStateSheet;
  final ui.Image? groundTileset;
  final ui.Image? skyPlatformTileset;
  final ui.Image? propsSheet;
  final ui.Image? skyBg;
  final ui.Image? gateArchImg;
  final ui.Image? grassTreeImg;
  final ui.Image? cloudPlatformImg;
  final ui.Image? enemiesSheet;
  final ui.Image? heroGearSheet;
  final ui.Image? petsSheet;
  final String equippedTrailId;
  final String equippedGearId;
  final String equippedPetId;
  final double petX;
  final double petY;
  final bool shieldActive;
  final bool parachuteActive;
  final bool magnetActive;
  final bool dashActive;
  final bool megaHeroActive;
  final List<Offset> heroTrailHistory;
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
  final List<WonderWaterGap> waterGaps;
  final List<WonderSpike> spikes;
  final List<WonderSceneryProp> sceneryProps;
  final List<WonderCoin> coins;
  final List<WonderCrystalCoin> crystalCoins;
  final List<WonderSlime> slimes;
  final List<WonderFlowerItem> flowers;
  final List<WonderParticle> particles;
  final List<FloatingPopup> popups;
  final List<double> gatePositions;
  final List<double> arenaStartXs;
  final Set<int> openedGates;
  final Map<int, double> gateOpenProgress;
  final int activeZoneIndex;
  final double goalX;
  final bool goalReached;
  final bool hasBoss;
  final BossArchetype bossArchetype;
  final int bossHp;
  final int bossMaxHp;
  final double bossX;
  final double bossY;
  final bool bossFacingLeft;
  final BossPhase bossPhase;
  final bool bossHitFlash;
  final List<WonderBossProjectile> bossProjectiles;
  final List<WonderBossStar> bossStars;
  final Offset shakeOffset;

  @override
  void paint(Canvas canvas, Size size) {
    final groundScreenY = size.height * 0.78;

    canvas.save();
    if (shakeOffset != Offset.zero) {
      canvas.translate(shakeOffset.dx, shakeOffset.dy);
    }

    // 1-4. Cohesive Pixel-Art Sky, Clouds & Distant Mountains Backdrop
    if (skyBg != null) {
      _drawPixelSkyBackdrop(canvas, size, groundScreenY);
    } else {
      _drawSky(canvas, size);
      _drawCloudsAndStars(canvas, size, groundScreenY);
      _drawDistantIslands(canvas, size, groundScreenY);
      _drawMidgroundHills(canvas, size, groundScreenY);
    }

    // 5. Extruded 2.5D Ground Platform (PixelLab tilemap)
    _drawExtrudedGround(canvas, size, groundScreenY);

    // 5a. Background pixel-art island trees (drawn ON top of grass turf so roots blend right in!)
    _drawSceneryProps(canvas, size, groundScreenY);

    // 5b. Dedicated Answer Arena signpost marker
    _drawAnswerArenaMarkers(canvas, size, groundScreenY);

    // 5b. Dynamic 2.5D Floating Platforms, Bounce Pads, Spikes & Sky Boost Rings
    _drawPlatforms(canvas, size, groundScreenY);
    _drawBouncePads(canvas, size, groundScreenY);
    _drawSpikes(canvas, size, groundScreenY);
    _drawBoostRings(canvas, size, groundScreenY);

    // 6. Pixel-art Crystal Zone Gates
    _drawGates(canvas, size, groundScreenY);

    // 7. 2.5D Question Answer Blocks
    _drawAnswerBlocks(canvas, size, groundScreenY);

    // 8. Collectible Coins & 3 Secret Stage Crystal Coins
    _drawCoins(canvas, size, groundScreenY);
    _drawCrystalCoins(canvas, size, groundScreenY);

    // 9. Wonder Flowers
    _drawWonderFlowers(canvas, size, groundScreenY);

    // 10. Patrolling Slimes
    _drawSlimes(canvas, size, groundScreenY);

    // 11. Goal Pedestal, Treasure Chest & Interactive Stage 5 Boss Battle!
    _drawGoalChest(canvas, size, groundScreenY);
    if (hasBoss) {
      _drawBossAndProjectiles(canvas, size, groundScreenY);
    }

    // 12. Hero Explorer (with dynamic shadow & squash-and-stretch)
    _drawHero(canvas, size, groundScreenY);

    // 13. Sparkle Particles & Floating Score Popups
    _drawParticlesAndPopups(canvas, size, groundScreenY);

    canvas.restore();
  }

  void _drawPixelSkyBackdrop(Canvas canvas, Size size, double groundY) {
    final bg = skyBg!;
    // Crop bottom 18px ground strip from 320x180 backdrop -> clean 320x162 sky + mountains!
    const src = Rect.fromLTWH(0, 0, 320, 162);
    // Lock horizontal tile width to a constant so opening/closing question panels,
    // hints, or scratchpads NEVER causes parallax sky horizontal position jumps!
    const bgW = 760.0;
    final naturalH = bgW * (162.0 / 320.0);
    final bgH = max(groundY + 8.0, naturalH);
    final topY = (groundY + 6.0 - bgH).floorToDouble();
    final scrollX = (cameraX * 0.16).roundToDouble();
    final firstTile = (scrollX / bgW).floor() - 1;
    final count = (size.width / bgW).ceil() + 3;

    // FilterQuality.low eliminates jagged nearest-neighbor shimmer on scaled parallax sky!
    final paint = Paint()..filterQuality = FilterQuality.low;
    if (wonderMode) {
      paint.colorFilter = const ColorFilter.mode(
        Color(0x66A855F7),
        BlendMode.srcATop,
      );
    } else if (biome.name == 'Senja Emas') {
      paint.colorFilter = const ColorFilter.mode(
        Color(0x55EA580C),
        BlendMode.srcATop,
      );
    } else if (biome.name == 'Langit Awan') {
      paint.colorFilter = const ColorFilter.mode(
        Color(0x386366F1),
        BlendMode.srcATop,
      );
    } else if (biome.name == 'Malam Berbintang') {
      paint.colorFilter = const ColorFilter.mode(
        Color(0x881E1B4B),
        BlendMode.srcATop,
      );
    }

    for (int k = 0; k < count; k++) {
      final idx = firstTile + k;
      final x = (idx * bgW - scrollX).floorToDouble();
      canvas.drawImageRect(
        bg,
        src,
        Rect.fromLTWH(x, topY, bgW + 2.0, bgH),
        paint,
      );
    }

    // Add twinkling pixel stars during Wonder Mode or Starry Night biome
    if (wonderMode || biome.showStars) {
      final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.9);
      for (int i = 0; i < 24; i++) {
        final sx =
            ((i * 137.0 - cameraX * 0.1 + time * 12) % (size.width + 40)) - 20;
        final sy = 18.0 + (i * 47 % max(40, (groundY * 0.45).toInt()));
        final s = 2.0 + sin(time * 4.5 + i).abs() * 2.0;
        canvas.drawRect(Rect.fromCenter(center: Offset(sx, sy), width: s, height: s), starPaint);
      }
    }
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
    for (final prop in sceneryProps) {
      final sx = prop.worldX - cameraX;
      if (sx < -120 || sx > size.width + 120) continue;
      final drawH = 104.0 * prop.scale;
      if (grassTreeImg != null) {
        // Soft grass-contact shadow + trunk seated solidly inside the green turf (groundY + 12)
        canvas.drawOval(
          Rect.fromCenter(center: Offset(sx, groundY + 6), width: 48 * prop.scale, height: 10),
          Paint()..color = const Color(0xFF14532D).withValues(alpha: 0.32),
        );
        final dst = Rect.fromLTWH(
          sx - drawH / 2,
          groundY + 12 - drawH,
          drawH,
          drawH,
        );
        canvas.drawImageRect(
          grassTreeImg!,
          Rect.fromLTWH(
            0,
            0,
            grassTreeImg!.width.toDouble(),
            grassTreeImg!.height.toDouble(),
          ),
          dst,
          Paint()
            ..filterQuality = FilterQuality.none
            ..color = Colors.white.withValues(alpha: 0.94),
        );
      } else if (propsSheet != null) {
        _drawPropSprite(
          canvas,
          index: prop.propIndex,
          center: Offset(sx, groundY + 8 - drawH * 0.5),
          drawSize: drawH,
          scaleX: 1.0,
          scaleY: 1.0,
        );
      }
    }
  }

  void _drawExtrudedGround(Canvas canvas, Size size, double groundY) {
    // 0. Draw animated shimmering water/sky abyss inside any visible waterGaps
    for (final gap in waterGaps) {
      final gx1 = gap.startX - cameraX;
      final gx2 = gap.endX - cameraX;
      if (gx2 < -20 || gx1 > size.width + 20) continue;

      final waterTop = groundY + 14.0;
      final waterRect = Rect.fromLTRB(gx1 - 2, waterTop, gx2 + 2, size.height);
      final waterColors = wonderMode
          ? const [Color(0xFFC084FC), Color(0xFF6B21A8)]
          : const [Color(0xFF38BDF8), Color(0xFF0369A1)];
      canvas.drawRect(
        waterRect,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, waterTop),
            Offset(0, size.height),
            waterColors,
          ),
      );
      // Animated wave crest along the water surface
      final wavePath = Path()..moveTo(gx1 - 2, waterTop + 6);
      for (double wx = gx1; wx <= gx2; wx += 14) {
        final wy = waterTop + sin(time * 5.2 + (wx + cameraX) * 0.08) * 3.5;
        wavePath.lineTo(wx, wy);
      }
      wavePath
        ..lineTo(gx2 + 2, waterTop + 10)
        ..lineTo(gx1 - 2, waterTop + 10)
        ..close();
      canvas.drawPath(
        wavePath,
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
    }

    // Build clip path excluding waterGaps so solid ground tiles cut cleanly at cliff edges
    canvas.save();
    if (waterGaps.isNotEmpty) {
      final solidPath = Path();
      double cursor = -60.0;
      final visibleGaps = waterGaps
          .where((g) => (g.endX - cameraX) > -60 && (g.startX - cameraX) < size.width + 60)
          .toList()
        ..sort((a, b) => a.startX.compareTo(b.startX));
      for (final g in visibleGaps) {
        final left = (g.startX - cameraX).clamp(-60.0, size.width + 60.0);
        final right = (g.endX - cameraX).clamp(-60.0, size.width + 60.0);
        if (left > cursor) {
          solidPath.addRect(Rect.fromLTRB(cursor, groundY - 24, left, size.height + 40));
        }
        if (right > cursor) cursor = right;
      }
      if (cursor < size.width + 60.0) {
        solidPath.addRect(Rect.fromLTRB(cursor, groundY - 24, size.width + 60.0, size.height + 40));
      }
      canvas.clipPath(solidPath);
    }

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
    } else {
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

    canvas.restore();

    // Crisp cliff edge borders on both sides of each visible water gap
    final cliffPaint = Paint()
      ..color = const Color(0xFF451A03)
      ..strokeWidth = 3.0;
    for (final gap in waterGaps) {
      final gx1 = gap.startX - cameraX;
      final gx2 = gap.endX - cameraX;
      if (gx2 < -20 || gx1 > size.width + 20) continue;
      canvas.drawLine(Offset(gx1, groundY - 2), Offset(gx1, size.height), cliffPaint);
      canvas.drawLine(Offset(gx2, groundY - 2), Offset(gx2, size.height), cliffPaint);
    }
  }

  void _drawSpikes(Canvas canvas, Size size, double groundY) {
    for (final sp in spikes) {
      final sx = sp.worldX - cameraX;
      if (sx < -60 || sx > size.width + 60) continue;
      final baseY = groundY - sp.worldY + 2;
      final count = max(2, (sp.width / 14).round());
      final toothW = sp.width / count;
      final left = sx - sp.width / 2;

      final fillPaint = Paint()
        ..color = wonderMode ? const Color(0xFFEC4899) : const Color(0xFFEF4444);
      final shinePaint = Paint()..color = const Color(0xFFFDE047);
      final outlinePaint = Paint()
        ..color = const Color(0xFF450A0A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeJoin = StrokeJoin.round;

      for (int i = 0; i < count; i++) {
        final tx = left + i * toothW;
        final peakH = 19.0 + (i.isEven ? 4.0 : 0.0);
        final path = Path()
          ..moveTo(tx, baseY)
          ..lineTo(tx + toothW * 0.5, baseY - peakH)
          ..lineTo(tx + toothW, baseY)
          ..close();
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, outlinePaint);
        // Tiny highlight glisten on each crystal tooth
        canvas.drawCircle(
          Offset(tx + toothW * 0.45, baseY - peakH * 0.55),
          1.8,
          shinePaint,
        );
      }
    }
  }

  void _drawAnswerArenaMarkers(Canvas canvas, Size size, double groundY) {
    for (int i = 0; i < arenaStartXs.length; i++) {
      final startX = arenaStartXs[i] - cameraX;
      if (startX < -80 || startX > size.width + 80) continue;

      final solved = openedGates.contains(i);

      // Cute wooden signpost firmly planted INTO the grass (bottom at groundY + 4, no floating!)
      final postX = startX - 6;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(postX - 3.5, groundY - 46, 7, 50),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF78350F),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(postX - 3.5, groundY - 46, 7, 50),
          const Radius.circular(3),
        ),
        Paint()
          ..color = const Color(0xFF451A03)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      final signRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(postX, groundY - 52), width: 60, height: 22),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        signRect,
        Paint()..color = solved ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
      );
      canvas.drawRRect(
        signRect,
        Paint()
          ..color = const Color(0xFF451A03)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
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
      tp.paint(canvas, Offset(postX - tp.width / 2, groundY - 52 - tp.height / 2));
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

      // Fluffy Pixel-Art Crumbling Cloud Platform (brightened & sized to match walkable width!)
      if (p.moveType == PlatformMoveType.crumblingCloud) {
        final cloudAlpha = p.crumbling ? (0.55 + 0.45 * sin(time * 36).abs()) : 1.0;
        if (cloudPlatformImg != null) {
          final paint = Paint()
            ..filterQuality = FilterQuality.none
            ..color = Colors.white.withValues(alpha: cloudAlpha)
            ..colorFilter = ColorFilter.mode(
              p.crumbling
                  ? const Color(0x88FEF08A)
                  : const Color(0xCCFFFFFF),
              BlendMode.srcATop,
            );
          final dst = Rect.fromCenter(
            center: Offset(sx + wobbleX, topY + 10),
            width: p.width + 44,
            height: 60,
          );
          canvas.drawImageRect(
            cloudPlatformImg!,
            Rect.fromLTWH(
              0,
              0,
              cloudPlatformImg!.width.toDouble(),
              cloudPlatformImg!.height.toDouble(),
            ),
            dst,
            paint,
          );
          continue;
        }
        final basePaint = Paint()
          ..color = const Color(0xFFCBD5E1).withValues(alpha: 0.85 * cloudAlpha);
        final topPaint = Paint()
          ..color = (p.crumbling ? const Color(0xFFFEF08A) : Colors.white)
              .withValues(alpha: cloudAlpha);
        final puffRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(left, topY + 2, p.width, p.height),
          const Radius.circular(14),
        );
        canvas.drawRRect(puffRect.shift(const Offset(0, 4)), basePaint);
        canvas.drawRRect(puffRect, topPaint);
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
        // Firmly rooted into the grass (no floating gap!)
        _drawPropSprite(
          canvas,
          index: WonderPropIndex.bouncePad,
          center: Offset(sx, baseY + 5 - drawSize * 0.5 * scaleY),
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
      if (screenX < -80 || screenX > size.width + 80) continue;
      final progress = (gateOpenProgress[i] ?? (openedGates.contains(i) ? 1.0 : 0.0))
          .clamp(0.0, 1.0);
      if (progress >= 1.0) continue; // Fully sunk cleanly into the ground!

      if (gateArchImg != null) {
        final src = Rect.fromLTWH(
          0,
          0,
          gateArchImg!.width.toDouble(),
          gateArchImg!.height.toDouble(),
        );
        const drawW = 82.0;
        const drawH = 124.0;
        // Smooth ease-in sink downward into the earth + subtle stone rumble while opening
        final eased = progress * progress;
        final sinkY = eased * (drawH + 14.0);
        final rumbleX =
            (progress > 0.0 && progress < 0.85) ? sin(time * 55) * 3.0 : 0.0;

        // Clip right at groundY + 12 so the obelisk sits deeply IN the grass and sinks cleanly into earth!
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(screenX, groundY + 8),
            width: 58 * (1.0 - eased),
            height: 11 * (1.0 - eased),
          ),
          Paint()..color = const Color(0xFF14532D).withValues(alpha: 0.35),
        );
        canvas.save();
        canvas.clipRect(Rect.fromLTWH(screenX - drawW, 0, drawW * 2, groundY + 12));
        canvas.drawImageRect(
          gateArchImg!,
          src,
          Rect.fromLTWH(
            screenX + rumbleX - drawW / 2,
            groundY + 14 - drawH + sinkY,
            drawW,
            drawH,
          ),
          Paint()..filterQuality = FilterQuality.none,
        );
        canvas.restore();

        // Crisp floating golden lock badge fades out quickly once unlocked
        final lockAlpha = (1.0 - progress * 3.5).clamp(0.0, 1.0);
        if (lockAlpha > 0.02) {
          final bob = sin(time * 4.2) * 3.5;
          final badgeCenter = Offset(screenX, groundY - drawH - 6 + bob);
          final badgeRect = RRect.fromRectAndRadius(
            Rect.fromCenter(center: badgeCenter, width: 30, height: 30),
            const Radius.circular(8),
          );
          canvas.drawRRect(
            badgeRect.shift(const Offset(0, 3)),
            Paint()..color = const Color(0xFF78350F).withValues(alpha: lockAlpha),
          );
          canvas.drawRRect(
            badgeRect,
            Paint()..color = const Color(0xFFF59E0B).withValues(alpha: lockAlpha),
          );
          canvas.drawRRect(
            badgeRect,
            Paint()
              ..color = const Color(0xFFFEF08A).withValues(alpha: lockAlpha)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.0,
          );
          final lockTp = TextPainter(
            text: TextSpan(
              text: '🔒',
              style: TextStyle(
                fontSize: 14,
                color: Colors.white.withValues(alpha: lockAlpha),
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          lockTp.paint(
            canvas,
            Offset(
              badgeCenter.dx - lockTp.width / 2,
              badgeCenter.dy - lockTp.height / 2,
            ),
          );
        }
        continue;
      }

      if (progress > 0.5) continue;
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
    const letters = ['A', 'B', 'C', 'D'];
    for (final block in blocks) {
      final sx = block.worldX - cameraX;
      if (sx < -120 || sx > size.width + 120) continue;

      final isActiveZone = block.zoneIndex == activeZoneIndex;
      final zoneAlpha = (isActiveZone || block.solved) ? 1.0 : 0.62;
      final wonderBob = wonderMode ? sin(time * 6 + block.optionIndex) * 5.0 : 0.0;
      final shakeX = block.shakeTimer > 0
          ? sin(block.shakeTimer * 48) * 6.0 * (block.shakeTimer / 0.35)
          : 0.0;
      final sy = groundY - block.worldY - block.bounceOffset + wonderBob;

      final w = block.width;
      final h = block.height;
      const extrudeY = 8.0;
      const radius = Radius.circular(8); // Crisp retro pixel-box corners!

      // Ground shadow under floating block
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(sx + shakeX, groundY - 6),
          width: w * 0.72,
          height: 10,
        ),
        Paint()..color = Colors.black.withValues(alpha: 0.14 * zoneAlpha),
      );

      // Cohesive 16-bit pixel block colors
      Color frontTop;
      Color frontBottom;
      Color extrudeColor;
      Color outlineColor;
      if (block.solved) {
        frontTop = const Color(0xFF34D399);
        frontBottom = const Color(0xFF059669);
        extrudeColor = const Color(0xFF065F46);
        outlineColor = const Color(0xFF064E3B);
      } else if (block.hit && !block.isCorrect) {
        frontTop = const Color(0xFFCBD5E1);
        frontBottom = const Color(0xFF94A3B8);
        extrudeColor = const Color(0xFF64748B);
        outlineColor = const Color(0xFF334155);
      } else {
        frontTop = wonderMode ? const Color(0xFFFDE047) : const Color(0xFFFCD34D);
        frontBottom = wonderMode ? const Color(0xFFF97316) : const Color(0xFFF59E0B);
        extrudeColor = wonderMode ? const Color(0xFF9A3412) : const Color(0xFFB45309);
        outlineColor = const Color(0xFF451A03); // Dark pixel-art outline matching tileset!
      }

      final left = sx + shakeX - w / 2;
      final top = sy - h / 2;

      // 1. Extruded 3D pixel base
      final baseRRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top + extrudeY, w, h),
        radius,
      );
      canvas.drawRRect(
        baseRRect,
        Paint()..color = extrudeColor.withValues(alpha: zoneAlpha),
      );

      // 2. Main Front Face
      final frontRect = Rect.fromLTWH(left, top, w, h);
      final frontRRect = RRect.fromRectAndRadius(frontRect, radius);
      canvas.drawRRect(
        frontRRect,
        Paint()
          ..shader = ui.Gradient.linear(
            frontRect.topCenter,
            frontRect.bottomCenter,
            [
              frontTop.withValues(alpha: zoneAlpha),
              frontBottom.withValues(alpha: zoneAlpha),
            ],
          ),
      );

      // 3. Crisp pixel inner highlight bevel (top & left edge)
      canvas.drawRect(
        Rect.fromLTWH(left + 4, top + 3, w - 8, 4),
        Paint()..color = Colors.white.withValues(alpha: 0.45 * zoneAlpha),
      );

      // 4. Crisp dark pixel-art outline around full block
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, w, h + extrudeY),
          radius,
        ),
        Paint()
          ..color = outlineColor.withValues(alpha: 0.9 * zoneAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );

      // 5. Small pixel corner rivets + A/B/C/D option tag on top-left
      final rivetPaint = Paint()..color = outlineColor.withValues(alpha: 0.45 * zoneAlpha);
      for (final off in [
        Offset(left + w - 8, top + 8),
        Offset(left + 8, top + h - 8),
        Offset(left + w - 8, top + h - 8),
      ]) {
        canvas.drawRect(
          Rect.fromCenter(center: off, width: 4, height: 4),
          rivetPaint,
        );
      }

      // Option letter pill (A, B, C, D)
      final tagRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 5, top + 5, 16, 15),
        const Radius.circular(4),
      );
      canvas.drawRRect(
        tagRect,
        Paint()..color = outlineColor.withValues(alpha: 0.65 * zoneAlpha),
      );
      final tagTp = TextPainter(
        text: TextSpan(
          text: letters[block.optionIndex % 4],
          style: TextStyle(
            color: Colors.white.withValues(alpha: zoneAlpha),
            fontSize: 9.5,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tagTp.paint(
        canvas,
        Offset(left + 13 - tagTp.width / 2, top + 12.5 - tagTp.height / 2),
      );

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
            color: (block.hit && !block.isCorrect
                    ? const Color(0xFF475569)
                    : Colors.white)
                .withValues(alpha: zoneAlpha),
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: 0.5 * zoneAlpha),
                offset: const Offset(0, 1.5),
                blurRadius: 1,
              ),
            ],
          ),
        ),
        textAlign: TextAlign.center,
        maxLines: 2,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: w - 12);
      tp.paint(
        canvas,
        Offset(sx + shakeX - tp.width / 2, sy + 4 - tp.height / 2),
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

  void _drawCrystalCoins(Canvas canvas, Size size, double groundY) {
    for (final c in crystalCoins) {
      if (c.collected) continue;
      final sx = c.worldX - cameraX;
      if (sx < -60 || sx > size.width + 60) continue;
      final bob = sin(time * 4.2 + c.index * 1.4) * 6.5;
      final sy = groundY - c.worldY + bob;

      // Radiant cyan-violet halo
      canvas.drawCircle(
        Offset(sx, sy),
        32,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(sx, sy),
            32,
            [
              const Color(0xFF67E8F9).withValues(alpha: 0.72),
              const Color(0xFFA855F7).withValues(alpha: 0.28),
              Colors.transparent,
            ],
            const [0.0, 0.55, 1.0],
          ),
      );

      // Crisp faceted diamond crystal gem
      final gem = Path()
        ..moveTo(sx, sy - 20)
        ..lineTo(sx + 15, sy - 5)
        ..lineTo(sx, sy + 20)
        ..lineTo(sx - 15, sy - 5)
        ..close();
      canvas.drawPath(gem, Paint()..color = const Color(0xFF06B6D4));
      final topFacet = Path()
        ..moveTo(sx, sy - 20)
        ..lineTo(sx + 15, sy - 5)
        ..lineTo(sx, sy - 2)
        ..lineTo(sx - 15, sy - 5)
        ..close();
      canvas.drawPath(topFacet, Paint()..color = const Color(0xFFA5F3FC));
      canvas.drawPath(
        gem,
        Paint()
          ..color = const Color(0xFF164E63)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeJoin = StrokeJoin.round,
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

      if (s.type == WonderEnemyType.cloudBird) {
        final birdY = s.currentY(time);
        final sy = groundY - birdY;
        final dir = s.speed >= 0 ? 1.0 : -1.0;
        final flap = sin(time * 16) * 8.0;

        // Ground shadow far below flying bird
        canvas.drawOval(
          Rect.fromCenter(center: Offset(sx, groundY + 4), width: 28, height: 7),
          Paint()..color = Colors.black.withValues(alpha: 0.14),
        );

        // PixelLab Cloud Bird sprite (faces RIGHT naturally)
        if (_drawEnemySprite(
          canvas,
          index: WonderEnemySpriteIndex.cloudBird,
          center: Offset(sx, sy),
          drawSize: 58,
          scaleX: dir * (1.0 + sin(time * 14) * 0.05),
          scaleY: s.squashed ? 0.38 : (1.0 - sin(time * 14) * 0.06),
        )) {
          continue;
        }

        canvas.save();
        canvas.translate(sx, sy);
        canvas.scale(dir, s.squashed ? 0.4 : 1.0);
        // Fallback cute pixel-styled sky-blue cloud bird
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 40, height: 28),
          Paint()..color = const Color(0xFF38BDF8),
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 40, height: 28),
          Paint()
            ..color = const Color(0xFF0C4A6E)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4,
        );
        // Wing flapping
        canvas.drawOval(
          Rect.fromCenter(center: Offset(-4, -8 + flap * 0.5), width: 20, height: 12),
          Paint()..color = const Color(0xFFE0F2FE),
        );
        // Cute eye & golden beak
        canvas.drawCircle(const Offset(10, -4), 3.5, Paint()..color = Colors.white);
        canvas.drawCircle(const Offset(11.5, -4), 1.8, Paint()..color = const Color(0xFF0F172A));
        final beak = Path()
          ..moveTo(18, -2)
          ..lineTo(27, 2)
          ..lineTo(18, 6)
          ..close();
        canvas.drawPath(beak, Paint()..color = const Color(0xFFF59E0B));
        canvas.restore();
        continue;
      }

      if (s.type == WonderEnemyType.crab) {
        final scuttle = s.squashed ? 0.0 : sin(time * 14).abs() * 3.0;
        final sy = groundY - 22 - scuttle;
        canvas.drawOval(
          Rect.fromCenter(center: Offset(sx, groundY + 5), width: 44, height: 9),
          Paint()..color = Colors.black.withValues(alpha: 0.22),
        );

        // PixelLab Beach Crab sprite
        if (_drawEnemySprite(
          canvas,
          index: WonderEnemySpriteIndex.crab,
          center: Offset(sx, s.squashed ? groundY - 10 : sy),
          drawSize: 56,
          scaleX: s.squashed ? 1.35 : (1.0 + sin(time * 12) * 0.05),
          scaleY: s.squashed ? 0.35 : (1.0 - sin(time * 12) * 0.05),
        )) {
          continue;
        }

        canvas.save();
        canvas.translate(sx, s.squashed ? groundY - 6 : groundY - 14 - scuttle);
        canvas.scale(1.0, s.squashed ? 0.35 : 1.0);
        // Fallback cute coral beach crab body + snapping claws
        final snap = sin(time * 10) * 4.0;
        canvas.drawCircle(Offset(-22, -10 + snap), 7, Paint()..color = const Color(0xFFEF4444));
        canvas.drawCircle(Offset(22, -10 - snap), 7, Paint()..color = const Color(0xFFEF4444));
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 42, height: 26),
          Paint()..color = const Color(0xFFF97316),
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 42, height: 26),
          Paint()
            ..color = const Color(0xFF7C2D12)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4,
        );
        canvas.drawCircle(const Offset(-8, -6), 4, Paint()..color = Colors.white);
        canvas.drawCircle(const Offset(8, -6), 4, Paint()..color = Colors.white);
        canvas.drawCircle(const Offset(-7.5, -6), 2, Paint()..color = const Color(0xFF0F172A));
        canvas.drawCircle(const Offset(7.5, -6), 2, Paint()..color = const Color(0xFF0F172A));
        canvas.restore();
        continue;
      }

      final hop = s.squashed ? 0.0 : (sin(time * 7 + s.minX) * 6.0).abs();
      final sy = groundY - 22 - hop;

      // Ground shadow
      canvas.drawOval(
        Rect.fromCenter(center: Offset(sx, groundY + 4), width: 38, height: 10),
        Paint()..color = Colors.black.withValues(alpha: 0.22),
      );

      // Slime sprite naturally faces LEFT, so flip horizontally when moving RIGHT (speed >= 0)
      final scaleX = s.squashed ? 1.45 : (s.speed >= 0 ? -1.0 : 1.0);
      final scaleY = s.squashed ? 0.35 : (1.0 + sin(time * 7) * 0.07);

      _drawSprite(
        canvas,
        index: WonderSpriteIndex.slime,
        center: Offset(sx, s.squashed ? groundY - 10 : sy),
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

    final chestLocked = hasBoss && bossHp > 0;
    final bounce = goalReached
        ? sin(time * 12).abs() * 14.0
        : (chestLocked ? 0.0 : sin(time * 3) * 3.0);
    _drawSprite(
      canvas,
      index: WonderSpriteIndex.treasureChest,
      center: Offset(sx, groundY - 52 - bounce),
      drawSize: hasBoss ? 92 : 76,
      scaleX: 1.0,
      scaleY: 1.0,
      fallbackColor: const Color(0xFFF59E0B),
    );
    if (chestLocked) {
      final lockTp = TextPainter(
        text: const TextSpan(
          text: '🔒',
          style: TextStyle(fontSize: 22),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      lockTp.paint(canvas, Offset(sx - lockTp.width / 2, groundY - 102));
    }
  }

  void _drawBossAndProjectiles(Canvas canvas, Size size, double groundY) {
    // 1. Magic Counter Stars floating in the Boss Arena
    for (final star in bossStars) {
      if (star.collected) continue;
      final sx = star.x - cameraX;
      if (sx < -60 || sx > size.width + 60) continue;
      final sy = groundY - star.y + sin(time * 6.5) * 7.0;
      canvas.drawCircle(
        Offset(sx, sy),
        28,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(sx, sy),
            28,
            [
              const Color(0xFFFDE047).withValues(alpha: 0.75),
              const Color(0xFFF59E0B).withValues(alpha: 0.25),
              Colors.transparent,
            ],
          ),
      );
      final tp = TextPainter(
        text: const TextSpan(
          text: '⭐',
          style: TextStyle(fontSize: 26),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(sx - tp.width / 2, sy - tp.height / 2));
    }

    // 2. Boss Shockwave Orbs
    for (final proj in bossProjectiles) {
      final px = proj.x - cameraX;
      if (px < -40 || px > size.width + 40) continue;
      final py = groundY - proj.y;
      canvas.drawCircle(
        Offset(px, py),
        proj.radius + 9,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(px, py),
            proj.radius + 9,
            [
              const Color(0xFFE879F9).withValues(alpha: 0.75),
              const Color(0xFF9333EA).withValues(alpha: 0.25),
              Colors.transparent,
            ],
          ),
      );
      canvas.drawCircle(
        Offset(px, py),
        proj.radius,
        Paint()..color = const Color(0xFF9333EA),
      );
      canvas.drawCircle(
        Offset(px, py),
        proj.radius,
        Paint()
          ..color = const Color(0xFF3B0764)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
      canvas.drawCircle(
        Offset(px - 3, py - 3),
        proj.radius * 0.42,
        Paint()..color = const Color(0xFFFDE047),
      );
    }

    // 3. Guardian Pulau Boss Entity
    if (bossHp <= 0 && bossPhase == BossPhase.defeated) return;
    final bx = bossX - cameraX;
    if (bx < -140 || bx > size.width + 140) return;

    final isStunned = bossPhase == BossPhase.stunned;
    final isTelegraph = bossPhase == BossPhase.telegraph;
    final isAngry = bossHp <= 2 && bossHp > 0;
    final wobble = isStunned
        ? sin(time * 26) * 4.0
        : (isTelegraph ? sin(time * 42) * 3.5 : 0.0);
    final by = groundY - bossY - 46;

    // Ground shadow beneath Boss
    final shadowScale = (1.0 - (bossY / 260.0)).clamp(0.35, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(bx, groundY + 4),
        width: 78 * shadowScale,
        height: 14 * shadowScale,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.28 * shadowScale),
    );

    // Phase aura behind Boss
    final auraColor = isStunned
        ? const Color(0xFFFDE047)
        : (isAngry ? const Color(0xFFEF4444) : const Color(0xFFA855F7));
    canvas.drawCircle(
      Offset(bx, by),
      62,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(bx, by),
          62,
          [
            auraColor.withValues(alpha: 0.55),
            Colors.transparent,
          ],
        ),
    );

    final bossSpriteIdx = switch (bossArchetype) {
      BossArchetype.crystalGuardian => WonderEnemySpriteIndex.guardianBoss,
      BossArchetype.giantCrabKing => WonderEnemySpriteIndex.crab,
      BossArchetype.skyCloudDragon => WonderEnemySpriteIndex.cloudBird,
    };
    final bossDrawSize =
        bossArchetype == BossArchetype.giantCrabKing ? 118.0 : 110.0;
    // CloudBird sprite faces RIGHT naturally, while Guardian faces LEFT
    final dirX = bossArchetype == BossArchetype.skyCloudDragon
        ? (bossFacingLeft ? -1.0 : 1.0)
        : (bossFacingLeft ? 1.0 : -1.0);
    final sxScale = dirX * (isStunned ? 1.12 : 1.0 + sin(time * 6) * 0.05);
    final syScale = isStunned ? 0.84 : (1.0 - sin(time * 6) * 0.05);

    if (!_drawEnemySprite(
      canvas,
      index: bossSpriteIdx,
      center: Offset(bx + wobble, by),
      drawSize: bossDrawSize,
      scaleX: sxScale,
      scaleY: syScale,
    )) {
      _drawSprite(
        canvas,
        index: WonderSpriteIndex.slime,
        center: Offset(bx + wobble, by),
        drawSize: 96,
        scaleX: sxScale,
        scaleY: syScale,
        fallbackColor: const Color(0xFF9333EA),
      );
    }
    // Add floating royal crown above Giant Crab King & Sky Cloud Boss!
    if (bossArchetype != BossArchetype.crystalGuardian) {
      _drawGoldenCrown(canvas, bx + wobble, by - 44);
    }

    // White hit-flash overlay when stomped
    if (bossHitFlash) {
      canvas.drawCircle(
        Offset(bx, by),
        46,
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
    }

    // Status cue above Boss: Telegraph "!", Stunned "💫 INJAK!", or Hearts
    final cueText = isTelegraph
        ? '⚠️ AWAS!'
        : isStunned
            ? '💫 INJAK SEKARANG!'
            : '👑 ${'❤️' * bossHp}';
    final cueColor = isTelegraph
        ? const Color(0xFFFCA5A5)
        : isStunned
            ? const Color(0xFFFDE047)
            : Colors.white;
    final tp = TextPainter(
      text: TextSpan(
        text: cueText,
        style: TextStyle(
          color: cueColor,
          fontSize: isStunned ? 12.5 : 11.5,
          fontWeight: FontWeight.w900,
          shadows: const [Shadow(color: Colors.black87, offset: Offset(0, 1.5))],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(bx - tp.width / 2, by - 66 + sin(time * 8) * 3));
  }

  void _drawHero(Canvas canvas, Size size, double groundY) {
    final sx = heroX - cameraX;
    final drawSize = megaHeroActive ? 116.0 : 86.0;
    // All 3 unified 92x92 mannequin sheets share the exact same ~13px boot padding
    const bottomPadFraction = 13.0 / 92.0;

    // 0. Draw Equipped Cute Pixel Pet Companion grounded 0px flush on floor!
    final petItem = ShopCatalog.byId(equippedPetId);
    if (petItem != null &&
        petItem.category == ShopCategory.pet &&
        petsSheet != null) {
      final px = petX - cameraX;
      if (px > -80 && px < size.width + 80) {
        final isStarBot = petItem.spriteIndex == 2;
        final petSize = 48.0;
        // Exact measured bottom padding in 64x64 cells (cat=8px, dragon=6px, bot floats)
        final bottomPadFrac = switch (petItem.spriteIndex) {
          0 => 8.0 / 64.0,
          1 => 6.0 / 64.0,
          _ => 14.0 / 64.0,
        };
        final moving = (heroX - petX).abs() > 50 || heroVx.abs() > 20;
        final trotPhase = sin(time * (moving ? 12.0 : 4.5));
        final hop = isStarBot
            ? (10.0 + sin(time * 5.0) * 5.0)
            : (moving ? trotPhase.abs() * 7.0 : 0.0);
        final squashX = isStarBot ? 1.0 : (1.0 - (moving ? trotPhase.abs() * 0.08 : 0.0));
        final squashY = isStarBot ? 1.0 : (1.0 + (moving ? trotPhase.abs() * 0.09 : 0.0));
        final tilt = isStarBot ? 0.0 : (moving ? trotPhase * 0.09 : 0.0);

        final petGroundY = groundY - petY + 2.0;
        final petCenterY = petGroundY - hop - petSize * (0.5 - bottomPadFrac);
        final petDir = heroX >= petX ? 1.0 : -1.0;

        // Ground shadow directly beneath pet's feet (scales down when hopping!)
        final shScale = (1.0 - hop / 48.0).clamp(0.55, 1.0);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(px, petGroundY),
            width: 30 * shScale,
            height: 7 * shScale,
          ),
          Paint()..color = Colors.black.withValues(alpha: 0.24 * shScale),
        );

        final srcRect = Rect.fromLTWH(petItem.spriteIndex * 64.0, 0, 64, 64);
        canvas.save();
        canvas.translate(px, petCenterY);
        canvas.rotate(tilt);
        canvas.scale(petDir * squashX, squashY);
        canvas.drawImageRect(
          petsSheet!,
          srcRect,
          Rect.fromCenter(center: Offset.zero, width: petSize, height: petSize),
          Paint()..filterQuality = FilterQuality.none,
        );
        canvas.restore();
      }
    }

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
    final bootOffsetFromCenter = drawSize * (0.5 - bottomPadFraction);
    final sy = feetScreenY - bootOffsetFromCenter;

    // Surface-aware contact shadow (sits on the platform when standing on a platform!)
    final shadowFactor = (1.0 - (heightAboveSurface / 220.0)).clamp(0.28, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(sx, shadowSurfaceY),
        width: (megaHeroActive ? 54 : 40) * shadowFactor,
        height: 9 * shadowFactor,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.30 * shadowFactor),
    );

    // Crown Aura shop cosmetic: soft royal purple-gold halo behind hero
    if (equippedTrailId == 'crown_aura') {
      canvas.drawCircle(
        Offset(sx, sy),
        40,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(sx, sy),
            40,
            [
              const Color(0xFFFDE047).withValues(alpha: 0.45),
              const Color(0xFF8B5CF6).withValues(alpha: 0.22),
              Colors.transparent,
            ],
            const [0.0, 0.6, 1.0],
          ),
      );
    }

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

    // Smooth 5-stripe Rainbow Ribbon Trail behind hero when rainbow_trail equipped!
    if (equippedTrailId == 'rainbow_trail' && heroTrailHistory.length >= 2) {
      _drawRainbowRibbon(canvas, groundY);
    }

    // Dash Boots speed lines when running fast!
    if (dashActive && heroVx.abs() > 140) {
      final lineDir = facingRight ? -1.0 : 1.0;
      final dashPaint = Paint()
        ..color = const Color(0xFFFDE047).withValues(alpha: 0.75)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      for (int i = 0; i < 3; i++) {
        final ly = sy - 14.0 + i * 14.0;
        final len = 18.0 + ((time * 90 + i * 11) % 14.0);
        final startX = sx + lineDir * (24.0 + i * 5.0);
        canvas.drawLine(
          Offset(startX, ly),
          Offset(startX + lineDir * len, ly),
          dashPaint,
        );
      }
    }

    // Magnet Badge inward pulsing rings when Magnet is equipped!
    if (magnetActive) {
      final pulse = 1.0 - ((time * 1.4) % 1.0); // shrinks inward toward hero!
      final r = 24.0 + pulse * 44.0;
      canvas.drawCircle(
        Offset(sx, sy),
        r,
        Paint()
          ..color = const Color(0xFFEF4444).withValues(alpha: (1.0 - pulse) * 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    final heroStateRow = switch (heroAnimState) {
      HeroAnimState.idle => 0,
      HeroAnimState.walk => 1,
      HeroAnimState.jump => 2,
      HeroAnimState.hurt => 3,
    };

    canvas.save();
    canvas.translate(sx, sy);
    canvas.rotate(tilt);

    // Back Gear (Jetpack / Crystal Wings) snugly anchored per-frame behind hero
    canvas.save();
    canvas.scale(dirSign * heroSquashX, heroSquashY);
    HeroGearRenderer.drawBackGear(
      canvas,
      gearSheet: heroGearSheet,
      equippedGearId: equippedGearId,
      drawSize: drawSize,
      time: time,
      characterIndex: characterIndex,
      stateRow: heroStateRow,
      frameIndex: animFrame,
      isJumping: heroAnimState == HeroAnimState.jump,
    );
    canvas.restore();

    _drawCharacterFrame(
      canvas,
      state: heroAnimState,
      frameIndex: animFrame,
      drawSize: drawSize,
      scaleX: dirSign * heroSquashX,
      scaleY: heroSquashY,
      hurtFlash: isHurtFlashing,
    );

    // Head Gear (Pirate Hat / Wizard Hat) locked pixel-for-pixel to head per-frame!
    canvas.save();
    canvas.scale(dirSign * heroSquashX, heroSquashY);
    HeroGearRenderer.drawHeadGear(
      canvas,
      gearSheet: heroGearSheet,
      equippedGearId: equippedGearId,
      drawSize: drawSize,
      characterIndex: characterIndex,
      stateRow: heroStateRow,
      frameIndex: animFrame,
    );
    canvas.restore();
    canvas.restore();

    // Glossy Bubble Shield Badge with breathing pulse & curved specular highlight!
    if (shieldActive) {
      final pulse = 1.0 + sin(time * 5.0) * 0.03;
      final shieldR = drawSize * 0.48 * pulse;
      canvas.drawCircle(
        Offset(sx, sy),
        shieldR,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(sx - shieldR * 0.25, sy - shieldR * 0.25),
            shieldR * 1.1,
            [
              Colors.white.withValues(alpha: 0.22),
              const Color(0xFF38BDF8).withValues(alpha: 0.14),
              const Color(0xFF8B5CF6).withValues(alpha: 0.28),
            ],
            const [0.0, 0.65, 1.0],
          ),
      );
      canvas.drawCircle(
        Offset(sx, sy),
        shieldR,
        Paint()
          ..color = const Color(0xFF67E8F9).withValues(alpha: 0.90)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
      // Curved glass reflection arc at top-right of bubble
      canvas.drawArc(
        Rect.fromCircle(center: Offset(sx, sy), radius: shieldR * 0.78),
        -pi * 0.38,
        pi * 0.28,
        false,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.78)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
      );
    }

    // Crisp 2D Cartoon Parachute Canopy + 4 suspension cords attached to shoulders!
    if (parachuteActive) {
      _drawCartoonParachute(canvas, sx, sy, drawSize);
    }

    // Crisp Vector Golden Crown with Ruby & Sapphire gems (replaces blurry emoji!)
    if (equippedTrailId == 'crown_aura') {
      _drawGoldenCrown(canvas, sx, sy - drawSize * 0.48 + sin(time * 5.0) * 3.0);
    }
  }

  bool _drawEnemySprite(
    Canvas canvas, {
    required int index,
    required Offset center,
    required double drawSize,
    required double scaleX,
    required double scaleY,
  }) {
    final sheet = enemiesSheet;
    if (sheet == null) return false;
    final src = Rect.fromLTWH(
      index * WonderEnemySpriteIndex.tileSize,
      0,
      WonderEnemySpriteIndex.tileSize,
      WonderEnemySpriteIndex.tileSize,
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
    return true;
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

  void _drawRainbowRibbon(Canvas canvas, double groundY) {
    const stripeColors = [
      Color(0xFFEF4444),
      Color(0xFFF59E0B),
      Color(0xFF22C55E),
      Color(0xFF38BDF8),
      Color(0xFFA855F7),
    ];
    final count = heroTrailHistory.length;
    for (int s = 0; s < stripeColors.length; s++) {
      final offsetY = (s - 2) * 4.2;
      for (int i = 0; i < count - 1; i++) {
        final t = (i + 1) / count;
        final p1 = heroTrailHistory[i];
        final p2 = heroTrailHistory[i + 1];
        canvas.drawLine(
          Offset(p1.dx - cameraX, groundY - p1.dy - 26 + offsetY),
          Offset(p2.dx - cameraX, groundY - p2.dy - 26 + offsetY),
          Paint()
            ..color = stripeColors[s].withValues(alpha: t * 0.78)
            ..strokeWidth = 3.8 * (0.4 + 0.6 * t)
            ..strokeCap = StrokeCap.round,
        );
      }
    }
  }

  void _drawCartoonParachute(Canvas canvas, double sx, double sy, double drawSize) {
    final sway = (heroVx / 320.0).clamp(-0.22, 0.22) + sin(time * 6.0) * 0.05;
    final canopyW = drawSize * 0.82;
    final canopyH = drawSize * 0.36;
    final canopyY = sy - drawSize * 0.72;

    canvas.save();
    // Anchor rotation around hero's upper torso/shoulders
    final shoulderY = sy - drawSize * 0.06;
    canvas.translate(sx, shoulderY);
    canvas.rotate(-sway);
    canvas.translate(-sx, -shoulderY);

    // 4 taut suspension cords connecting canopy rim directly to hero's shoulders
    final cordPaint = Paint()
      ..color = const Color(0xFF334155)
      ..strokeWidth = 1.6;
    final leftShoulder = Offset(sx - 9, shoulderY);
    final rightShoulder = Offset(sx + 9, shoulderY);
    canvas.drawLine(Offset(sx - canopyW * 0.44, canopyY + 4), leftShoulder, cordPaint);
    canvas.drawLine(Offset(sx - canopyW * 0.16, canopyY + 3), leftShoulder, cordPaint);
    canvas.drawLine(Offset(sx + canopyW * 0.16, canopyY + 3), rightShoulder, cordPaint);
    canvas.drawLine(Offset(sx + canopyW * 0.44, canopyY + 4), rightShoulder, cordPaint);

    // 3-panel dome canopy (Red - White - Gold)
    final domeRect = Rect.fromCenter(
      center: Offset(sx, canopyY + 4),
      width: canopyW,
      height: canopyH * 2,
    );
    canvas.drawArc(domeRect, pi, pi, true, Paint()..color = const Color(0xFFEF4444));
    // Center cream-white panel
    final midRect = Rect.fromCenter(
      center: Offset(sx, canopyY + 4),
      width: canopyW * 0.46,
      height: canopyH * 2,
    );
    canvas.drawArc(midRect, pi, pi, true, Paint()..color = const Color(0xFFFEF9C3));
    // Crisp dark outline & top finial button
    canvas.drawArc(
      domeRect,
      pi,
      pi,
      true,
      Paint()
        ..color = const Color(0xFF1E293B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(
      Offset(sx, canopyY + 4 - canopyH),
      3.5,
      Paint()..color = const Color(0xFFF59E0B),
    );

    // Subtle upward wind glide lines beside canopy
    final windPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.65)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    final wy = ((time * 45) % 14.0);
    canvas.drawLine(
      Offset(sx - canopyW * 0.56, canopyY + 12 - wy),
      Offset(sx - canopyW * 0.56, canopyY + 2 - wy),
      windPaint,
    );
    canvas.drawLine(
      Offset(sx + canopyW * 0.56, canopyY + 16 - wy),
      Offset(sx + canopyW * 0.56, canopyY + 6 - wy),
      windPaint,
    );
    canvas.restore();
  }

  void _drawGoldenCrown(Canvas canvas, double cx, double cy) {
    final path = Path()
      ..moveTo(cx - 11, cy + 5)
      ..lineTo(cx - 13, cy - 5)
      ..lineTo(cx - 5, cy)
      ..lineTo(cx, cy - 8)
      ..lineTo(cx + 5, cy)
      ..lineTo(cx + 13, cy - 5)
      ..lineTo(cx + 11, cy + 5)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFACC15));
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF78350F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round,
    );
    // Center ruby & side sapphire jewels
    canvas.drawCircle(Offset(cx, cy + 1), 2.3, Paint()..color = const Color(0xFFEF4444));
    canvas.drawCircle(Offset(cx - 6.5, cy + 2), 1.6, Paint()..color = const Color(0xFF38BDF8));
    canvas.drawCircle(Offset(cx + 6.5, cy + 2), 1.6, Paint()..color = const Color(0xFF38BDF8));
  }

  void _drawParticlesAndPopups(Canvas canvas, Size size, double groundY) {
    for (final p in particles) {
      final sx = p.x - cameraX;
      final sy = groundY - p.y;
      final alpha = (p.life / p.maxLife).clamp(0.0, 1.0);
      final r = p.size * (0.45 + 0.55 * alpha);
      final paint = Paint()..color = p.color.withValues(alpha: alpha);

      if (p.shape == ParticleShape.star) {
        canvas.save();
        canvas.translate(sx, sy);
        canvas.rotate(p.rotation + time * 4.0);
        final star = Path();
        for (int i = 0; i < 10; i++) {
          final rad = i.isEven ? r * 1.45 : r * 0.62;
          final ang = (i * pi / 5) - pi / 2;
          final pt = Offset(cos(ang) * rad, sin(ang) * rad);
          if (i == 0) {
            star.moveTo(pt.dx, pt.dy);
          } else {
            star.lineTo(pt.dx, pt.dy);
          }
        }
        star.close();
        canvas.drawPath(star, paint);
        canvas.drawCircle(Offset.zero, r * 0.35, Paint()..color = Colors.white.withValues(alpha: alpha));
        canvas.restore();
      } else if (p.shape == ParticleShape.diamond) {
        canvas.save();
        canvas.translate(sx, sy);
        canvas.rotate(p.rotation + time * 2.5);
        final dia = Path()
          ..moveTo(0, -r * 1.55)
          ..lineTo(r * 0.85, 0)
          ..lineTo(0, r * 1.55)
          ..lineTo(-r * 0.85, 0)
          ..close();
        canvas.drawPath(dia, paint);
        canvas.drawPath(
          dia,
          Paint()
            ..color = Colors.white.withValues(alpha: alpha * 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1,
        );
        canvas.restore();
      } else {
        canvas.drawCircle(Offset(sx, sy), r, paint);
      }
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
