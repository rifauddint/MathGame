import '../models/question.dart';
import '../widgets/wonder_world_painter.dart';

/// Shared physics constants tuned via `.agents/skills/platformer/SKILL.md`.
/// Units are world pixels and seconds.
class WonderPhysicsConfig {
  /// Generous 1480 px zone width so kids enjoy a rich ~840 px parkour adventure
  /// between every math question!
  static const double zoneWidth = 1480.0;
  static const double moveSpeed = 285.0;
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
  /// Leaves ~840 px of pure platforming parkour before each question!
  static const double answerArenaOffsetX = 880.0;

  /// Hero spawn X in Zone 0 (always kept clear of bounce pads/hazards!).
  static const double heroSpawnX = 90.0;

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
/// Each zone (1480 px) is cleanly split into TWO non-overlapping sections:
/// 1. **Extended Platforming Parkour Area** (`zoneStart + 190` .. `zoneStart + 820`):
///    Safe 180 px entry runway (never spawns hero on a bounce pad!), followed by
///    a rich ~630 px platforming sequence across 5 distinct archetypes.
/// 2. **Dedicated Answer Arena** (`zoneStart + 880` .. `zoneStart + 1405`):
///    Clean, distraction-free question stage with 3 varied non-monotonous
///    formations — zero moving hazards, zero slimes, zero bounce pads/boost rings.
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
      final parkourType = (z + stageNumber - 1) % 5;
      final arenaPattern = (z + stageNumber - 1) % 3;

      // Lush background trees in open breathing room (never overlapping gates or signposts)
      sceneryProps.addAll([
        WonderSceneryProp(
          worldX: zoneStart + 150,
          propIndex: WonderPropIndex.islandTree,
          scale: 1.12 + (z % 2) * 0.14,
        ),
        WonderSceneryProp(
          worldX: zoneStart + 690,
          propIndex: WonderPropIndex.islandTree,
          scale: 1.04,
        ),
      ]);

      // =======================================================================
      // SECTION A: EXTENDED PARKOUR ADVENTURE (zoneStart + 210 .. zoneStart + 820)
      // Safe entry runway (0..190) ensures hero NEVER spawns on a bounce pad!
      // =======================================================================
      if (parkourType == 0) {
        // Archetype 0: Tangga Trampolin & Lembah Slime
        bouncePads.add(WonderBouncePad(worldX: zoneStart + 225));
        platforms.addAll([
          WonderPlatform(baseX: zoneStart + 340, baseY: 72, width: 120),
          WonderPlatform(baseX: zoneStart + 510, baseY: 112, width: 124),
          WonderPlatform(baseX: zoneStart + 690, baseY: 76, width: 120),
        ]);
        coins.addAll([
          WonderCoin(worldX: zoneStart + 280, worldY: 145),
          WonderCoin(worldX: zoneStart + 340, worldY: 124),
          WonderCoin(worldX: zoneStart + 510, worldY: 164),
          WonderCoin(worldX: zoneStart + 690, worldY: 128),
        ]);
        slimes.add(
          WonderSlime(
            minX: zoneStart + 410,
            maxX: zoneStart + 640,
            worldX: zoneStart + 520,
            speed: stageNumber >= 3 ? 78 : 62,
            type: stageNumber >= 3 ? WonderEnemyType.crab : WonderEnemyType.slime,
          ),
        );
      } else if (parkourType == 1) {
        // Archetype 1: Jembatan Langit Geser & Wonder Flower
        bouncePads.add(WonderBouncePad(worldX: zoneStart + 220));
        platforms.addAll([
          WonderPlatform(
            baseX: zoneStart + 405,
            baseY: 76,
            width: 136,
            moveType: PlatformMoveType.horizontal,
            moveRange: 80,
            moveSpeed: 1.5,
            phase: z * 0.7,
          ),
          WonderPlatform(baseX: zoneStart + 655, baseY: 96, width: 128),
        ]);
        coins.addAll([
          WonderCoin(worldX: zoneStart + 355, worldY: 136),
          WonderCoin(worldX: zoneStart + 405, worldY: 152),
          WonderCoin(worldX: zoneStart + 455, worldY: 136),
          WonderCoin(worldX: zoneStart + 655, worldY: 148),
        ]);
        flowers.add(WonderFlowerItem(worldX: zoneStart + 220, worldY: 222));
        slimes.add(
          WonderSlime(
            minX: zoneStart + 320,
            maxX: zoneStart + 580,
            worldX: zoneStart + 450,
            speed: 64,
          ),
        );
      } else if (parkourType == 2) {
        // Archetype 2: Lift Kristal -> Cincin Turbo Udara -> Puncak Koin
        platforms.addAll([
          WonderPlatform(
            baseX: zoneStart + 250,
            baseY: 72,
            width: 112,
            moveType: PlatformMoveType.vertical,
            moveRange: 28,
            moveSpeed: 1.8,
            phase: z * 0.6,
          ),
          WonderPlatform(baseX: zoneStart + 505, baseY: 104, width: 128),
          WonderPlatform(baseX: zoneStart + 700, baseY: 70, width: 116),
        ]);
        boostRings.add(
          WonderBoostRing(worldX: zoneStart + 380, worldY: 148),
        );
        coins.addAll([
          WonderCoin(worldX: zoneStart + 465, worldY: 162),
          WonderCoin(worldX: zoneStart + 505, worldY: 174),
          WonderCoin(worldX: zoneStart + 545, worldY: 162),
          WonderCoin(worldX: zoneStart + 700, worldY: 122),
        ]);
        slimes.add(
          WonderSlime(
            minX: zoneStart + 390,
            maxX: zoneStart + 630,
            worldX: zoneStart + 510,
            speed: 68,
            type: stageNumber >= 3
                ? WonderEnemyType.cloudBird
                : WonderEnemyType.slime,
            baseY: stageNumber >= 3 ? 128 : 0,
          ),
        );
      } else if (parkourType == 3) {
        // Archetype 3: Lintasan Awan Rapuh (4 sequential Crumbling Clouds!)
        platforms.addAll([
          WonderPlatform(
            baseX: zoneStart + 240,
            baseY: 62,
            width: 96,
            moveType: PlatformMoveType.crumblingCloud,
          ),
          WonderPlatform(
            baseX: zoneStart + 380,
            baseY: 96,
            width: 96,
            moveType: PlatformMoveType.crumblingCloud,
          ),
          WonderPlatform(
            baseX: zoneStart + 525,
            baseY: 108,
            width: 96,
            moveType: PlatformMoveType.crumblingCloud,
          ),
          WonderPlatform(
            baseX: zoneStart + 670,
            baseY: 74,
            width: 96,
            moveType: PlatformMoveType.crumblingCloud,
          ),
        ]);
        coins.addAll([
          WonderCoin(worldX: zoneStart + 240, worldY: 112),
          WonderCoin(worldX: zoneStart + 380, worldY: 148),
          WonderCoin(worldX: zoneStart + 525, worldY: 160),
          WonderCoin(worldX: zoneStart + 670, worldY: 126),
        ]);
        slimes.add(
          WonderSlime(
            minX: zoneStart + 290,
            maxX: zoneStart + 630,
            worldX: zoneStart + 460,
            speed: 70,
          ),
        );
      } else {
        // Archetype 4: Taman Trampolin Ganda & Cincin Turbo + Wonder Flower
        bouncePads.addAll([
          WonderBouncePad(worldX: zoneStart + 225),
          WonderBouncePad(worldX: zoneStart + 575),
        ]);
        platforms.add(
          WonderPlatform(
            baseX: zoneStart + 400,
            baseY: 96,
            width: 124,
            moveType: PlatformMoveType.horizontal,
            moveRange: 54,
            moveSpeed: 1.65,
            phase: z * 0.5,
          ),
        );
        boostRings.add(
          WonderBoostRing(worldX: zoneStart + 680, worldY: 172),
        );
        coins.addAll([
          WonderCoin(worldX: zoneStart + 310, worldY: 165),
          WonderCoin(worldX: zoneStart + 400, worldY: 152),
          WonderCoin(worldX: zoneStart + 575, worldY: 168),
          WonderCoin(worldX: zoneStart + 740, worldY: 150),
        ]);
        flowers.add(WonderFlowerItem(worldX: zoneStart + 400, worldY: 215));
      }

      // =======================================================================
      // SECTION B: DEDICATED ANSWER ARENA (zoneStart + 880 .. zoneStart + 1405)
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
        blockYs = [
          hBlock,
          hBlock + 14,
          hBlock + 14,
          hBlock,
        ];
      } else if (arenaPattern == 1) {
        platforms.add(
          WonderPlatform(
            baseX: arenaX + 255,
            baseY: 54,
            width: 244,
          ),
        );
        blockYs = [
          hBlock,
          54 + hBlock,
          54 + hBlock,
          hBlock,
        ];
      } else {
        platforms.addAll([
          WonderPlatform(baseX: arenaX + 75, baseY: 50, width: 108),
          WonderPlatform(baseX: arenaX + 435, baseY: 50, width: 108),
        ]);
        blockYs = [
          50 + hBlock,
          hBlock,
          hBlock,
          50 + hBlock,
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
    final goalX = lastGate + 260;
    bouncePads.add(WonderBouncePad(worldX: lastGate + 75));
    coins.addAll([
      WonderCoin(worldX: lastGate + 115, worldY: 142),
      WonderCoin(worldX: lastGate + 155, worldY: 168),
      WonderCoin(worldX: lastGate + 195, worldY: 142),
    ]);
    sceneryProps.add(
      WonderSceneryProp(
        worldX: goalX + 74,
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
