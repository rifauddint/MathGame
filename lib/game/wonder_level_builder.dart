import '../models/question.dart';
import '../widgets/wonder_world_painter.dart';

/// Shared physics constants tuned via `.agents/skills/platformer/SKILL.md`.
/// Units are world pixels and seconds.
class WonderPhysicsConfig {
  static const double zoneWidth = 1080.0;
  static const double moveSpeed = 275.0;
  static const double riseGravity = 1320.0;
  static const double fallGravity = 2050.0; // 1.55x rise for crisp non-floaty fall
  static const double apexGravityFactor = 0.65;
  static const double terminalFallSpeed = -920.0;
  static const double jumpVelocity = 640.0;
  static const double wonderJumpVelocity = 745.0;
  static const double shortHopCutMultiplier = 0.56;
  static const double coyoteWindow = 0.12;
  static const double jumpBufferWindow = 0.12;

  /// Hero standing head height above feet (world units).
  static const double heroHeadHeight = 62.0;

  /// Ideal center Y of an answer block above its standing surface `S`:
  /// bottom = S + 109 (47 px walking headroom above hero's 62 px head)
  /// and comfortably below max head reach (~S + 217).
  static const double blockHeightAboveSurface = 142.0;

  /// Horizontal offset inside each zone where the dedicated Answer Arena starts.
  static const double answerArenaOffsetX = 480.0;

  /// Theoretical normal jump apex: v0^2 / (2 * riseGravity) ≈ 155.15 px.
  static double get theoreticalJumpApex =>
      (jumpVelocity * jumpVelocity) / (2 * riseGravity);
}

class WonderLevelData {
  const WonderLevelData({
    required this.biome,
    required this.blocks,
    required this.platforms,
    required this.bouncePads,
    required this.boostRings,
    required this.sceneryProps,
    required this.coins,
    required this.slimes,
    required this.flowers,
    required this.gatePositions,
    required this.arenaStartXs,
    required this.goalX,
  });

  final WonderBiomeTheme biome;
  final List<WonderAnswerBlock> blocks;
  final List<WonderPlatform> platforms;
  final List<WonderBouncePad> bouncePads;
  final List<WonderBoostRing> boostRings;
  final List<WonderSceneryProp> sceneryProps;
  final List<WonderCoin> coins;
  final List<WonderSlime> slimes;
  final List<WonderFlowerItem> flowers;
  final List<double> gatePositions;
  final List<double> arenaStartXs;
  final double goalX;
}

/// Builds mathematically verified, non-monotonous Mario-Wonder-style levels.
///
/// Each level (`stageNumber` 1..5) gets its own **Biome Theme** and rotates
/// across **5 distinct Parkour Archetypes** + **3 Answer Arena Formations**:
/// 1. **Platforming Parkour Area** (`zoneStart + 60` .. `zoneStart + 440`):
///    Terraced steps, horizontal moving sky-bridges, vertical crystal lifts,
///    crumbling clouds, twin bounce pads, sky boost rings, coins & slimes.
/// 2. **Dedicated Answer Arena** (`zoneStart + 480` .. `zoneStart + 970`):
///    Clean, distraction-free question stage — zero moving hazards, zero slimes,
///    zero bounce pads or boost rings colliding with answer blocks.
class WonderLevelBuilder {
  static WonderLevelData build(
    List<MathQuestion> questions, {
    int stageNumber = 1,
  }) {
    final biome = WonderBiomeTheme.forStage(stageNumber);
    final blocks = <WonderAnswerBlock>[];
    final platforms = <WonderPlatform>[];
    final bouncePads = <WonderBouncePad>[];
    final boostRings = <WonderBoostRing>[];
    final sceneryProps = <WonderSceneryProp>[];
    final coins = <WonderCoin>[];
    final slimes = <WonderSlime>[];
    final flowers = <WonderFlowerItem>[];
    final gatePositions = <double>[];
    final arenaStartXs = <double>[];

    const hBlock = WonderPhysicsConfig.blockHeightAboveSurface;
    const zW = WonderPhysicsConfig.zoneWidth;

    for (int z = 0; z < questions.length; z++) {
      final q = questions[z];
      final zoneStart = z * zW;
      // Rotate across 5 distinct parkour archetypes shifted by stageNumber!
      final parkourType = (z + stageNumber - 1) % 5;
      final arenaPattern = (z + stageNumber - 1) % 3;

      // Place lush background trees ONLY in open breathing room (never overlapping gates or signposts!)
      // Gate is at prevZone + 1005, signpost is at zoneStart + 474, bounce pads at ~100..115.
      sceneryProps.add(
        WonderSceneryProp(
          worldX: zoneStart + 215,
          propIndex: WonderPropIndex.islandTree,
          scale: 1.15 + (z % 2) * 0.14,
        ),
      );
      if (z % 2 == 0) {
        sceneryProps.add(
          WonderSceneryProp(
            worldX: zoneStart + 695, // Centered calmly behind the Answer Arena
            propIndex: WonderPropIndex.islandTree,
            scale: 1.05,
          ),
        );
      }

      // =======================================================================
      // SECTION A: PLATFORMING PARKOUR AREA (zoneStart + 60 .. zoneStart + 440)
      // 5 distinct, fun, non-monotonous archetypes!
      // =======================================================================
      if (parkourType == 0) {
        // Archetype 0: Tangga Trampolin (Bounce Pad + Terraced Steps)
        platforms.addAll([
          WonderPlatform(baseX: zoneStart + 185, baseY: 64, width: 112),
          WonderPlatform(baseX: zoneStart + 345, baseY: 104, width: 118),
        ]);
        bouncePads.add(WonderBouncePad(worldX: zoneStart + 95));
        coins.addAll([
          WonderCoin(worldX: zoneStart + 185, worldY: 114),
          WonderCoin(worldX: zoneStart + 345, worldY: 154),
          WonderCoin(worldX: zoneStart + 405, worldY: 132),
        ]);
      } else if (parkourType == 1) {
        // Archetype 1: Jembatan Langit & Wonder Flower
        platforms.add(
          WonderPlatform(
            baseX: zoneStart + 255,
            baseY: 74,
            width: 132,
            moveType: PlatformMoveType.horizontal,
            moveRange: 68,
            moveSpeed: 1.5,
            phase: z * 0.7,
          ),
        );
        bouncePads.add(WonderBouncePad(worldX: zoneStart + 115));
        coins.addAll([
          WonderCoin(worldX: zoneStart + 205, worldY: 134),
          WonderCoin(worldX: zoneStart + 255, worldY: 152),
          WonderCoin(worldX: zoneStart + 305, worldY: 134),
        ]);
        flowers.add(WonderFlowerItem(worldX: zoneStart + 115, worldY: 220));
        slimes.add(
          WonderSlime(
            minX: zoneStart + 175,
            maxX: zoneStart + 375,
            worldX: zoneStart + 275,
            speed: 62,
          ),
        );
      } else if (parkourType == 2) {
        // Archetype 2: Lift Kristal & Cincin Turbo Udara (Elevator -> Boost Ring!)
        platforms.addAll([
          WonderPlatform(
            baseX: zoneStart + 150,
            baseY: 72,
            width: 106,
            moveType: PlatformMoveType.vertical,
            moveRange: 28,
            moveSpeed: 1.8,
            phase: z * 0.6,
          ),
          WonderPlatform(baseX: zoneStart + 355, baseY: 102, width: 120),
        ]);
        boostRings.add(
          WonderBoostRing(worldX: zoneStart + 245, worldY: 145),
        );
        coins.addAll([
          WonderCoin(worldX: zoneStart + 325, worldY: 156),
          WonderCoin(worldX: zoneStart + 365, worldY: 168),
          WonderCoin(worldX: zoneStart + 400, worldY: 150),
        ]);
        slimes.add(
          WonderSlime(
            minX: zoneStart + 225,
            maxX: zoneStart + 410,
            worldX: zoneStart + 315,
            speed: 66,
          ),
        );
      } else if (parkourType == 3) {
        // Archetype 3: Lompatan Awan Rapuh (3 sequential Crumbling Cloud Platforms!)
        platforms.addAll([
          WonderPlatform(
            baseX: zoneStart + 135,
            baseY: 62,
            width: 92,
            moveType: PlatformMoveType.crumblingCloud,
          ),
          WonderPlatform(
            baseX: zoneStart + 255,
            baseY: 96,
            width: 92,
            moveType: PlatformMoveType.crumblingCloud,
          ),
          WonderPlatform(
            baseX: zoneStart + 375,
            baseY: 74,
            width: 92,
            moveType: PlatformMoveType.crumblingCloud,
          ),
        ]);
        coins.addAll([
          WonderCoin(worldX: zoneStart + 135, worldY: 112),
          WonderCoin(worldX: zoneStart + 255, worldY: 148),
          WonderCoin(worldX: zoneStart + 375, worldY: 124),
        ]);
        slimes.add(
          WonderSlime(
            minX: zoneStart + 165,
            maxX: zoneStart + 385,
            worldX: zoneStart + 270,
            speed: 70,
          ),
        );
      } else {
        // Archetype 4: Taman Trampolin Ganda & Cincin Turbo (Twin Bounce Pads + Boost Ring!)
        bouncePads.addAll([
          WonderBouncePad(worldX: zoneStart + 105),
          WonderBouncePad(worldX: zoneStart + 335),
        ]);
        platforms.add(
          WonderPlatform(
            baseX: zoneStart + 220,
            baseY: 96,
            width: 116,
            moveType: PlatformMoveType.horizontal,
            moveRange: 44,
            moveSpeed: 1.65,
            phase: z * 0.5,
          ),
        );
        boostRings.add(
          WonderBoostRing(worldX: zoneStart + 385, worldY: 175),
        );
        coins.addAll([
          WonderCoin(worldX: zoneStart + 165, worldY: 165),
          WonderCoin(worldX: zoneStart + 220, worldY: 152),
          WonderCoin(worldX: zoneStart + 335, worldY: 168),
        ]);
        flowers.add(WonderFlowerItem(worldX: zoneStart + 220, worldY: 215));
      }

      // =======================================================================
      // SECTION B: DEDICATED ANSWER ARENA (zoneStart + 480 .. zoneStart + 970)
      // Clean, zero moving hazards, varied non-monotonous formations!
      // =======================================================================
      final arenaX = zoneStart + WonderPhysicsConfig.answerArenaOffsetX;
      arenaStartXs.add(arenaX);

      final blockXs = [
        arenaX + 75,
        arenaX + 195,
        arenaX + 315,
        arenaX + 435,
      ];

      late final List<double> blockYs;
      if (arenaPattern == 0) {
        // Formation 0: Classic Gentle Arch on clean flat ground
        blockYs = [
          hBlock, // 142
          hBlock + 14, // 156
          hBlock + 14, // 156
          hBlock, // 142
        ];
      } else if (arenaPattern == 1) {
        // Formation 1: Twin Podium Stage (wide static center podium for middle 2 blocks)
        platforms.add(
          WonderPlatform(
            baseX: arenaX + 255,
            baseY: 54,
            width: 244,
          ),
        );
        blockYs = [
          hBlock, // 142 from ground
          54 + hBlock, // 196 from static podium
          54 + hBlock, // 196 from static podium
          hBlock, // 142 from ground
        ];
      } else {
        // Formation 2: Split Terraces (two cozy static mini-stages on outer blocks)
        platforms.addAll([
          WonderPlatform(baseX: arenaX + 75, baseY: 50, width: 108),
          WonderPlatform(baseX: arenaX + 435, baseY: 50, width: 108),
        ]);
        blockYs = [
          50 + hBlock, // 192 from left mini-stage
          hBlock, // 142 from ground
          hBlock, // 142 from ground
          50 + hBlock, // 192 from right mini-stage
        ];
      }

      for (int opt = 0; opt < q.options.length; opt++) {
        blocks.add(
          WonderAnswerBlock(
            zoneIndex: z,
            optionIndex: opt,
            label: q.options[opt],
            worldX: blockXs[opt],
            worldY: blockYs[opt],
            isCorrect: opt == q.correctIndex,
          ),
        );
      }

      final gateX = arenaX + 525;
      gatePositions.add(gateX);
    }

    // Celebratory final sprint after last gate -> Golden Treasure Chest!
    final lastGate = gatePositions.last;
    final goalX = lastGate + 240;
    bouncePads.add(WonderBouncePad(worldX: lastGate + 58));
    coins.addAll([
      WonderCoin(worldX: lastGate + 98, worldY: 142),
      WonderCoin(worldX: lastGate + 138, worldY: 168),
      WonderCoin(worldX: lastGate + 178, worldY: 142),
    ]);
    sceneryProps.add(
      WonderSceneryProp(
        worldX: goalX + 68,
        propIndex: WonderPropIndex.islandTree,
        scale: 1.25,
      ),
    );

    return WonderLevelData(
      biome: biome,
      blocks: blocks,
      platforms: platforms,
      bouncePads: bouncePads,
      boostRings: boostRings,
      sceneryProps: sceneryProps,
      coins: coins,
      slimes: slimes,
      flowers: flowers,
      gatePositions: gatePositions,
      arenaStartXs: arenaStartXs,
      goalX: goalX,
    );
  }
}
