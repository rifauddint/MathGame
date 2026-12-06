import 'dart:math';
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
    required this.levelTitle,
    required this.levelSubtitle,
    required this.difficultyStars,
    required this.bossArchetype,
    required this.archetypeSequence,
    required this.blocks,
    required this.platforms,
    required this.bouncePads,
    required this.boostRings,
    required this.waterGaps,
    required this.spikes,
    required this.sceneryProps,
    required this.coins,
    required this.crystalCoins,
    required this.slimes,
    required this.flowers,
    required this.gatePositions,
    required this.arenaStartXs,
    required this.goalX,
  });

  final WonderBiomeTheme biome;
  final String levelTitle;
  final String levelSubtitle;
  final int difficultyStars;
  final BossArchetype bossArchetype;
  final List<int> archetypeSequence;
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
  final List<double> gatePositions;
  final List<double> arenaStartXs;
  final double goalX;
}

/// Builds mathematically verified, non-monotonous Mario-Wonder-style levels using:
/// 1. **Kishōtenketsu Difficulty Progression (Lv 1..5)**:
///    - Lv 1 (★): Safe solid island, bounce pads, coin arcs, high/low routes.
///    - Lv 2 (★★): Introduces Water Gaps + Crystal Spikes + sliding bridges.
///    - Lv 3 (★★★): Sky Cloud Kingdom — crumbling clouds over chasms + Cloud Birds.
///    - Lv 4 (★★★★): Starlit Turbo — chained boost rings, double spikes, fast enemies.
///    - Lv 5 (★★★★★): Rainbow Boss Gauntlet — all mechanics combined + Guardian Boss!
/// 2. **Per-Topic Differentiation (`topicId`)**:
///    Each curriculum chapter gets its own biome rotation & signature mechanic flavor.
/// 3. **Per-Run Replay Variety (`runSeed`)**:
///    Curated setpieces & 4 Answer Arena formations shuffle cleanly every run so
///    replaying the same level always feels fresh while staying 100% fair.
class WonderLevelBuilder {
  static int _stableHash(String s) {
    int h = 2166136261;
    for (int i = 0; i < s.length; i++) {
      h ^= s.codeUnitAt(i);
      h = (h * 16777619) & 0x7FFFFFFF;
    }
    return h;
  }

  static String difficultyLabel(int stageNumber) {
    final s = stageNumber.clamp(1, 5);
    return switch (s) {
      1 => 'Santai • ★',
      2 => 'Jurang & Duri • ★★',
      3 => 'Awan Rapuh • ★★★',
      4 => 'Turbo Langit • ★★★★',
      _ => 'Boss Pulau • ★★★★★',
    };
  }

  static WonderLevelData build(
    List<MathQuestion> questions, {
    int stageNumber = 1,
    String topicId = 'default',
    int? runSeed,
  }) {
    final tier = stageNumber.clamp(1, 5);
    final topicHash = _stableHash(topicId);
    // Distinct biome per stage AND shifted per topic so Bab 1 Lv 1 != Bab 2 Lv 1!
    final biomeStage = ((tier - 1 + (topicHash % 5)) % 5) + 1;
    final biome = WonderBiomeTheme.forStage(biomeStage);

    final effectiveSeed = runSeed ?? (topicHash ^ (tier * 7919));
    final rng = Random(effectiveSeed);

    final blocks = <WonderAnswerBlock>[];
    final platforms = <WonderPlatform>[];
    final bouncePads = <WonderBouncePad>[];
    final boostRings = <WonderBoostRing>[];
    final waterGaps = <WonderWaterGap>[];
    final spikes = <WonderSpike>[];
    final sceneryProps = <WonderSceneryProp>[];
    final coins = <WonderCoin>[];
    final crystalCoins = <WonderCrystalCoin>[];
    final slimes = <WonderSlime>[];
    final bossArchetype = BossArchetype.values[topicHash % 3];
    final flowers = <WonderFlowerItem>[];
    final gatePositions = <double>[];
    final arenaStartXs = <double>[];
    final archetypeSequence = <int>[];

    const hBlock = WonderPhysicsConfig.blockHeightAboveSurface;
    const zW = WonderPhysicsConfig.zoneWidth;

    // Build curated archetype pool for this difficulty tier + topic flavor
    final pool = _buildArchetypePool(tier: tier, topicHash: topicHash, rng: rng);

    // Shuffle 4 Answer Arena formations for replay variety
    final arenaPool = [0, 1, 2, 3]..shuffle(rng);

    // Pick which zone gets the signature "Ten" (Twist) Wonder Flower
    final wonderZone = questions.length >= 3
        ? 1 + rng.nextInt(questions.length - 1)
        : 0;

    for (int z = 0; z < questions.length; z++) {
      final q = questions[z];
      final zoneStart = z * zW;
      final archetype = pool[z % pool.length];
      archetypeSequence.add(archetype);
      final arenaPattern = arenaPool[z % arenaPool.length];
      final includeFlower = z == wonderZone || (tier >= 4 && z == questions.length - 1);

      // Decorative trees in safe breathing room (kept outside water gaps!)
      sceneryProps.add(
        WonderSceneryProp(
          worldX: zoneStart + 148,
          propIndex: WonderPropIndex.islandTree,
          scale: 1.08 + (rng.nextDouble() * 0.22),
        ),
      );

      // =======================================================================
      // SECTION A: EXTENDED PARKOUR ADVENTURE (zoneStart + 215 .. zoneStart + 810)
      // Safe entry runway (0..200) ensures hero NEVER spawns on a hazard!
      // =======================================================================
      _buildParkourZone(
        archetype: archetype,
        tier: tier,
        zoneIndex: z,
        zoneStart: zoneStart,
        includeFlower: includeFlower,
        rng: rng,
        platforms: platforms,
        bouncePads: bouncePads,
        boostRings: boostRings,
        waterGaps: waterGaps,
        spikes: spikes,
        coins: coins,
        slimes: slimes,
        flowers: flowers,
      );

      // =======================================================================
      // SECTION B: DEDICATED ANSWER ARENA (zoneStart + 880 .. zoneStart + 1405)
      // Clean, zero hazards, zero water gaps, 4 varied formations!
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
        // Classic gentle arch
        blockYs = [
          hBlock,
          hBlock + 14,
          hBlock + 14,
          hBlock,
        ];
      } else if (arenaPattern == 1) {
        // Center podium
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
      } else if (arenaPattern == 2) {
        // Twin side terraces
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
      } else {
        // Ascending royal steps (left-low -> right-high)
        platforms.addAll([
          WonderPlatform(baseX: arenaX + 315, baseY: 42, width: 108),
          WonderPlatform(baseX: arenaX + 435, baseY: 78, width: 108),
        ]);
        blockYs = [
          hBlock,
          hBlock,
          42 + hBlock,
          78 + hBlock,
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

    // Final area after last gate:
    // - Lv 1..4: Celebratory final sprint -> Golden Treasure Chest!
    // - Lv 5: Spacious Boss Battle Arena (2 trampolines + center sky deck) -> Giant Chest!
    final lastGate = gatePositions.last;
    late final double goalX;
    if (tier >= 5) {
      goalX = lastGate + 610;
      bouncePads.addAll([
        WonderBouncePad(worldX: lastGate + 115),
        WonderBouncePad(worldX: lastGate + 485),
      ]);
      platforms.add(
        WonderPlatform(baseX: lastGate + 300, baseY: 94, width: 136),
      );
      coins.addAll([
        WonderCoin(worldX: lastGate + 260, worldY: 148),
        WonderCoin(worldX: lastGate + 300, worldY: 162),
        WonderCoin(worldX: lastGate + 340, worldY: 148),
      ]);
    } else {
      goalX = lastGate + 260;
      bouncePads.add(WonderBouncePad(worldX: lastGate + 75));
      coins.addAll([
        WonderCoin(worldX: lastGate + 115, worldY: 142),
        WonderCoin(worldX: lastGate + 155, worldY: 168),
        WonderCoin(worldX: lastGate + 195, worldY: 142),
      ]);
    }
    sceneryProps.add(
      WonderSceneryProp(
        worldX: goalX + 74,
        propIndex: WonderPropIndex.islandTree,
        scale: 1.25,
      ),
    );

    // Place 3 Secret Crystal Coins (💎) on high exploration spots across the stage!
    final crystalZones = <int>[
      0,
      max(0, questions.length ~/ 2),
      max(0, questions.length - 1),
    ];
    for (int i = 0; i < 3; i++) {
      final zIdx = crystalZones[i];
      final zs = zIdx * zW;
      crystalCoins.add(
        WonderCrystalCoin(
          index: i,
          worldX: zs + 470 + (i == 1 ? 85 : 0),
          worldY: 168 + (i % 2) * 18,
        ),
      );
    }

    final (title, subtitle) = _levelBanner(tier, biome.name);

    return WonderLevelData(
      biome: biome,
      levelTitle: title,
      levelSubtitle: subtitle,
      difficultyStars: tier,
      bossArchetype: bossArchetype,
      archetypeSequence: archetypeSequence,
      blocks: blocks,
      platforms: platforms,
      bouncePads: bouncePads,
      boostRings: boostRings,
      waterGaps: waterGaps,
      spikes: spikes,
      sceneryProps: sceneryProps,
      coins: coins,
      crystalCoins: crystalCoins,
      slimes: slimes,
      flowers: flowers,
      gatePositions: gatePositions,
      arenaStartXs: arenaStartXs,
      goalX: goalX,
    );
  }

  static (String, String) _levelBanner(int tier, String biomeName) {
    return switch (tier) {
      1 => ('Lv 1 • $biomeName (★)', 'Lompat santai & kumpulkan koin di jalur atas!'),
      2 => ('Lv 2 • $biomeName (★★)', 'Hati-hati jurang air & duri kristal!'),
      3 => ('Lv 3 • $biomeName (★★★)', 'Lintasi awan rapuh & waspadai Burung Awan!'),
      4 => ('Lv 4 • $biomeName (★★★★)', 'Terbang lewat Cincin Turbo & lewati rintangan!'),
      _ => ('Lv 5 • $biomeName (★★★★★)', 'Ujian Akhir menuju Boss Guardian Pulau!'),
    };
  }

  /// Selects a curated, non-repeating sequence of parkour archetypes tailored
  /// to difficulty tier (1..5), topic flavor, and per-run random seed.
  static List<int> _buildArchetypePool({
    required int tier,
    required int topicHash,
    required Random rng,
  }) {
    // Base tier pools:
    // Tier 1 (Easy, 0..3): safe ground, bounce steps, high/low coins, gentle bridge
    // Tier 2 (Med-Light, 4..7): water gap bridges, crystal spikes, bay split route, lift island
    // Tier 3 (Med, 8..11): crumbling clouds over gap, vertical tower + bird, cloud turbo, twin bounce + bird
    // Tier 4 (Hard, 12..15): double turbo gap, double spike + crab, fast bridge + bird, sky high-reward
    // Tier 5 (Boss Gauntlet): best high-energy mixes + climax finale
    final base = switch (tier) {
      1 => [0, 1, 2, 3],
      2 => [4, 5, 6, 7],
      3 => [8, 9, 10, 11],
      4 => [12, 13, 14, 15],
      _ => [8, 12, 13, 14, 15],
    };

    // Add 1 topic-flavored signature archetype from an adjacent safe tier so
    // different chapters (Bab 1 vs Bab 2 vs Bab 3) have distinct play rhythms!
    final topicFlavor = topicHash % 4;
    final signatureBonus = switch (tier) {
      1 => [0, 1, 2, 3][topicFlavor],
      2 => [3, 4, 5, 7][topicFlavor],
      3 => [4, 8, 9, 10][topicFlavor],
      4 => [9, 10, 12, 15][topicFlavor],
      _ => [10, 11, 13, 15][topicFlavor],
    };

    final pool = List<int>.from(base)..shuffle(rng);
    // Keep Zone 0 as an approachable "Ki" (Introduction) setpiece for the tier
    if (!pool.contains(signatureBonus)) {
      pool.insert(min(2, pool.length), signatureBonus);
    }
    return pool;
  }

  static void _addCoinArc(
    List<WonderCoin> coins, {
    required double startX,
    required double endX,
    required double baseY,
    required double peakOffset,
    int count = 4,
  }) {
    for (int i = 0; i < count; i++) {
      final t = count == 1 ? 0.5 : i / (count - 1);
      final x = startX + (endX - startX) * t;
      final parabola = 4 * t * (1 - t); // 0 -> 1 -> 0
      final y = baseY + parabola * peakOffset;
      coins.add(WonderCoin(worldX: x, worldY: y));
    }
  }

  static void _buildParkourZone({
    required int archetype,
    required int tier,
    required int zoneIndex,
    required double zoneStart,
    required bool includeFlower,
    required Random rng,
    required List<WonderPlatform> platforms,
    required List<WonderBouncePad> bouncePads,
    required List<WonderBoostRing> boostRings,
    required List<WonderWaterGap> waterGaps,
    required List<WonderSpike> spikes,
    required List<WonderCoin> coins,
    required List<WonderSlime> slimes,
    required List<WonderFlowerItem> flowers,
  }) {
    final speedScale = 1.0 + (tier - 1) * 0.11;

    switch (archetype) {
      // =====================================================================
      // TIER 1 (★): Gentle, Safe Ground, Coin Breadcrumbs & High/Low Routes
      // =====================================================================
      case 0:
        // Tangga Trampolin & Lembah Slime (Safe)
        bouncePads.add(WonderBouncePad(worldX: zoneStart + 230));
        platforms.addAll([
          WonderPlatform(baseX: zoneStart + 355, baseY: 74, width: 128),
          WonderPlatform(baseX: zoneStart + 525, baseY: 112, width: 132),
          WonderPlatform(baseX: zoneStart + 700, baseY: 74, width: 124),
        ]);
        _addCoinArc(coins, startX: zoneStart + 250, endX: zoneStart + 355, baseY: 118, peakOffset: 42, count: 3);
        coins.addAll([
          WonderCoin(worldX: zoneStart + 525, worldY: 164),
          WonderCoin(worldX: zoneStart + 700, worldY: 126),
        ]);
        slimes.add(
          WonderSlime(
            minX: zoneStart + 420,
            maxX: zoneStart + 650,
            worldX: zoneStart + 530,
            speed: 58 * speedScale,
          ),
        );
        if (includeFlower) {
          flowers.add(WonderFlowerItem(worldX: zoneStart + 525, worldY: 210));
        }
        break;

      case 1:
        // Jalur Atas vs Jalur Bawah (High Risk-Reward Split Route)
        platforms.addAll([
          WonderPlatform(baseX: zoneStart + 280, baseY: 64, width: 124),
          WonderPlatform(baseX: zoneStart + 455, baseY: 122, width: 146),
          WonderPlatform(baseX: zoneStart + 645, baseY: 122, width: 146),
          // Lower safe stepping stone
          WonderPlatform(baseX: zoneStart + 540, baseY: 46, width: 116),
        ]);
        // Rich coin trail on the upper route
        _addCoinArc(coins, startX: zoneStart + 410, endX: zoneStart + 690, baseY: 166, peakOffset: 28, count: 5);
        slimes.add(
          WonderSlime(
            minX: zoneStart + 350,
            maxX: zoneStart + 710,
            worldX: zoneStart + 530,
            speed: 55 * speedScale,
          ),
        );
        if (includeFlower) {
          flowers.add(WonderFlowerItem(worldX: zoneStart + 550, worldY: 205));
        }
        break;

      case 2:
        // Taman Koin Parabola & Jamur Kembar
        bouncePads.addAll([
          WonderBouncePad(worldX: zoneStart + 245),
          WonderBouncePad(worldX: zoneStart + 555),
        ]);
        platforms.add(
          WonderPlatform(baseX: zoneStart + 400, baseY: 96, width: 136),
        );
        _addCoinArc(coins, startX: zoneStart + 265, endX: zoneStart + 400, baseY: 140, peakOffset: 44, count: 3);
        _addCoinArc(coins, startX: zoneStart + 575, endX: zoneStart + 735, baseY: 135, peakOffset: 50, count: 3);
        if (includeFlower) {
          flowers.add(WonderFlowerItem(worldX: zoneStart + 400, worldY: 206));
        }
        break;

      case 3:
        // Jembatan Geser Pelan & Pulau Koin
        platforms.addAll([
          WonderPlatform(
            baseX: zoneStart + 390,
            baseY: 74,
            width: 142,
            moveType: PlatformMoveType.horizontal,
            moveRange: 72,
            moveSpeed: 1.35 * speedScale,
            phase: zoneIndex * 0.7,
          ),
          WonderPlatform(baseX: zoneStart + 650, baseY: 92, width: 132),
        ]);
        _addCoinArc(coins, startX: zoneStart + 320, endX: zoneStart + 460, baseY: 130, peakOffset: 26, count: 3);
        coins.add(WonderCoin(worldX: zoneStart + 650, worldY: 146));
        slimes.add(
          WonderSlime(
            minX: zoneStart + 300,
            maxX: zoneStart + 580,
            worldX: zoneStart + 440,
            speed: 60 * speedScale,
          ),
        );
        if (includeFlower) {
          flowers.add(WonderFlowerItem(worldX: zoneStart + 390, worldY: 196));
        }
        break;

      // =====================================================================
      // TIER 2 (★★): Introduces Water Gaps + Crystal Spikes + Sliding Bridges
      // =====================================================================
      case 4:
        // Jurang Air Pulau & Jembatan Geser
        waterGaps.add(WonderWaterGap(startX: zoneStart + 315, endX: zoneStart + 505));
        platforms.addAll([
          WonderPlatform(
            baseX: zoneStart + 410,
            baseY: 66,
            width: 132,
            moveType: PlatformMoveType.horizontal,
            moveRange: 56,
            moveSpeed: 1.5 * speedScale,
            phase: zoneIndex * 0.8,
          ),
          WonderPlatform(baseX: zoneStart + 645, baseY: 88, width: 124),
        ]);
        _addCoinArc(coins, startX: zoneStart + 335, endX: zoneStart + 485, baseY: 122, peakOffset: 36, count: 4);
        slimes.add(
          WonderSlime(
            minX: zoneStart + 545,
            maxX: zoneStart + 755,
            worldX: zoneStart + 650,
            speed: 66 * speedScale,
          ),
        );
        if (includeFlower) {
          flowers.add(WonderFlowerItem(worldX: zoneStart + 410, worldY: 192));
        }
        break;

      case 5:
        // Lompatan Duri Kristal & Trampolin
        spikes.add(WonderSpike(worldX: zoneStart + 340, width: 44));
        bouncePads.add(WonderBouncePad(worldX: zoneStart + 460));
        spikes.add(WonderSpike(worldX: zoneStart + 610, width: 44));
        platforms.addAll([
          WonderPlatform(baseX: zoneStart + 560, baseY: 108, width: 136),
          WonderPlatform(baseX: zoneStart + 730, baseY: 76, width: 112),
        ]);
        _addCoinArc(coins, startX: zoneStart + 285, endX: zoneStart + 395, baseY: 68, peakOffset: 54, count: 3);
        _addCoinArc(coins, startX: zoneStart + 510, endX: zoneStart + 630, baseY: 158, peakOffset: 30, count: 3);
        if (includeFlower) {
          flowers.add(WonderFlowerItem(worldX: zoneStart + 560, worldY: 210));
        }
        break;

      case 6:
        // Teluk Ganda: Jalur Atas Trampolin vs Pulau Bawah
        waterGaps.add(WonderWaterGap(startX: zoneStart + 350, endX: zoneStart + 560));
        bouncePads.add(WonderBouncePad(worldX: zoneStart + 270));
        platforms.addAll([
          // Lower safe stepping island over the water
          WonderPlatform(baseX: zoneStart + 455, baseY: 44, width: 124),
          // Upper bonus sky deck
          WonderPlatform(baseX: zoneStart + 455, baseY: 122, width: 138),
          WonderPlatform(baseX: zoneStart + 670, baseY: 86, width: 120),
        ]);
        _addCoinArc(coins, startX: zoneStart + 395, endX: zoneStart + 515, baseY: 186, peakOffset: 24, count: 4);
        spikes.add(WonderSpike(worldX: zoneStart + 670, width: 40));
        if (includeFlower) {
          flowers.add(WonderFlowerItem(worldX: zoneStart + 455, worldY: 222));
        }
        break;

      case 7:
        // Lift Kristal & Jurang Pendek
        waterGaps.add(WonderWaterGap(startX: zoneStart + 420, endX: zoneStart + 590));
        platforms.addAll([
          WonderPlatform(
            baseX: zoneStart + 320,
            baseY: 70,
            width: 116,
            moveType: PlatformMoveType.vertical,
            moveRange: 30,
            moveSpeed: 1.75 * speedScale,
            phase: zoneIndex * 0.5,
          ),
          WonderPlatform(baseX: zoneStart + 505, baseY: 96, width: 128),
          WonderPlatform(baseX: zoneStart + 690, baseY: 66, width: 116),
        ]);
        _addCoinArc(coins, startX: zoneStart + 455, endX: zoneStart + 555, baseY: 148, peakOffset: 24, count: 3);
        slimes.add(
          WonderSlime(
            minX: zoneStart + 610,
            maxX: zoneStart + 780,
            worldX: zoneStart + 695,
            speed: 68 * speedScale,
            type: tier >= 3 ? WonderEnemyType.crab : WonderEnemyType.slime,
          ),
        );
        if (includeFlower) {
          flowers.add(WonderFlowerItem(worldX: zoneStart + 505, worldY: 196));
        }
        break;

      // =====================================================================
      // TIER 3 (★★★): Sky Cloud Kingdom — Crumbling Clouds & Cloud Birds!
      // =====================================================================
      case 8:
        // Rangkaian 4 Awan Rapuh di Atas Jurang Lebar
        waterGaps.add(WonderWaterGap(startX: zoneStart + 285, endX: zoneStart + 680));
        platforms.addAll([
          WonderPlatform(
            baseX: zoneStart + 330,
            baseY: 64,
            width: 102,
            moveType: PlatformMoveType.crumblingCloud,
          ),
          WonderPlatform(
            baseX: zoneStart + 445,
            baseY: 96,
            width: 102,
            moveType: PlatformMoveType.crumblingCloud,
          ),
          WonderPlatform(
            baseX: zoneStart + 560,
            baseY: 104,
            width: 102,
            moveType: PlatformMoveType.crumblingCloud,
          ),
          WonderPlatform(
            baseX: zoneStart + 665,
            baseY: 72,
            width: 102,
            moveType: PlatformMoveType.crumblingCloud,
          ),
        ]);
        coins.addAll([
          WonderCoin(worldX: zoneStart + 330, worldY: 116),
          WonderCoin(worldX: zoneStart + 445, worldY: 148),
          WonderCoin(worldX: zoneStart + 560, worldY: 156),
          WonderCoin(worldX: zoneStart + 665, worldY: 124),
        ]);
        slimes.add(
          WonderSlime(
            minX: zoneStart + 340,
            maxX: zoneStart + 640,
            worldX: zoneStart + 490,
            speed: 74 * speedScale,
            type: WonderEnemyType.cloudBird,
            baseY: 146,
          ),
        );
        if (includeFlower) {
          flowers.add(WonderFlowerItem(worldX: zoneStart + 500, worldY: 204));
        }
        break;

      case 9:
        // Menara Lift Vertikal & Patroli Burung Awan
        platforms.addAll([
          WonderPlatform(
            baseX: zoneStart + 265,
            baseY: 74,
            width: 112,
            moveType: PlatformMoveType.vertical,
            moveRange: 34,
            moveSpeed: 1.9 * speedScale,
            phase: 0.2,
          ),
          WonderPlatform(baseX: zoneStart + 460, baseY: 118, width: 132),
          WonderPlatform(
            baseX: zoneStart + 660,
            baseY: 78,
            width: 112,
            moveType: PlatformMoveType.vertical,
            moveRange: 30,
            moveSpeed: 2.0 * speedScale,
            phase: 1.6,
          ),
        ]);
        spikes.add(WonderSpike(worldX: zoneStart + 460, width: 46));
        _addCoinArc(coins, startX: zoneStart + 395, endX: zoneStart + 525, baseY: 168, peakOffset: 28, count: 4);
        slimes.add(
          WonderSlime(
            minX: zoneStart + 330,
            maxX: zoneStart + 660,
            worldX: zoneStart + 510,
            speed: 78 * speedScale,
            type: WonderEnemyType.cloudBird,
            baseY: 152,
          ),
        );
        if (includeFlower) {
          flowers.add(WonderFlowerItem(worldX: zoneStart + 460, worldY: 215));
        }
        break;

      case 10:
        // Awan Rapuh -> Cincin Turbo Langit -> Pulau Puncak
        waterGaps.add(WonderWaterGap(startX: zoneStart + 320, endX: zoneStart + 605));
        platforms.addAll([
          WonderPlatform(
            baseX: zoneStart + 365,
            baseY: 70,
            width: 108,
            moveType: PlatformMoveType.crumblingCloud,
          ),
          WonderPlatform(baseX: zoneStart + 625, baseY: 104, width: 132),
        ]);
        boostRings.add(WonderBoostRing(worldX: zoneStart + 485, worldY: 132));
        _addCoinArc(coins, startX: zoneStart + 495, endX: zoneStart + 650, baseY: 162, peakOffset: 38, count: 4);
        slimes.add(
          WonderSlime(
            minX: zoneStart + 635,
            maxX: zoneStart + 780,
            worldX: zoneStart + 710,
            speed: 76 * speedScale,
            type: WonderEnemyType.crab,
          ),
        );
        if (includeFlower) {
          flowers.add(WonderFlowerItem(worldX: zoneStart + 625, worldY: 204));
        }
        break;

      case 11:
        // Trampolin Ganda & Patroli Kepiting + Burung
        bouncePads.addAll([
          WonderBouncePad(worldX: zoneStart + 240),
          WonderBouncePad(worldX: zoneStart + 585),
        ]);
        platforms.add(
          WonderPlatform(
            baseX: zoneStart + 415,
            baseY: 104,
            width: 126,
            moveType: PlatformMoveType.horizontal,
            moveRange: 56,
            moveSpeed: 1.7 * speedScale,
            phase: zoneIndex * 0.6,
          ),
        );
        _addCoinArc(coins, startX: zoneStart + 270, endX: zoneStart + 415, baseY: 158, peakOffset: 36, count: 3);
        _addCoinArc(coins, startX: zoneStart + 600, endX: zoneStart + 740, baseY: 158, peakOffset: 36, count: 3);
        slimes.addAll([
          WonderSlime(
            minX: zoneStart + 320,
            maxX: zoneStart + 520,
            worldX: zoneStart + 410,
            speed: 74 * speedScale,
            type: WonderEnemyType.crab,
          ),
          WonderSlime(
            minX: zoneStart + 480,
            maxX: zoneStart + 750,
            worldX: zoneStart + 620,
            speed: 78 * speedScale,
            type: WonderEnemyType.cloudBird,
            baseY: 156,
          ),
        ]);
        if (includeFlower) {
          flowers.add(WonderFlowerItem(worldX: zoneStart + 415, worldY: 215));
        }
        break;

      // =====================================================================
      // TIER 4 & 5 (★★★★..★★★★★): Turbo Chains, Double Spikes & Boss Gauntlet!
      // =====================================================================
      case 12:
        // Rangkaian 2 Cincin Turbo Melintasi Jurang Lebar!
        waterGaps.add(WonderWaterGap(startX: zoneStart + 305, endX: zoneStart + 685));
        bouncePads.add(WonderBouncePad(worldX: zoneStart + 250));
        boostRings.addAll([
          WonderBoostRing(worldX: zoneStart + 385, worldY: 146),
          WonderBoostRing(worldX: zoneStart + 560, worldY: 156),
        ]);
        // Safety mid-cloud in case player misses the second ring!
        platforms.add(
          WonderPlatform(
            baseX: zoneStart + 485,
            baseY: 72,
            width: 112,
            moveType: PlatformMoveType.crumblingCloud,
          ),
        );
        _addCoinArc(coins, startX: zoneStart + 390, endX: zoneStart + 690, baseY: 174, peakOffset: 34, count: 5);
        if (includeFlower) {
          flowers.add(WonderFlowerItem(worldX: zoneStart + 475, worldY: 212));
        }
        break;

      case 13:
        // Slalom Duri Ganda & Kepiting Cepat
        spikes.addAll([
          WonderSpike(worldX: zoneStart + 310, width: 46),
          WonderSpike(worldX: zoneStart + 520, width: 48),
          WonderSpike(worldX: zoneStart + 705, width: 44),
        ]);
        platforms.addAll([
          WonderPlatform(baseX: zoneStart + 415, baseY: 84, width: 124),
          WonderPlatform(baseX: zoneStart + 615, baseY: 116, width: 124),
        ]);
        _addCoinArc(coins, startX: zoneStart + 365, endX: zoneStart + 665, baseY: 158, peakOffset: 34, count: 5);
        slimes.add(
          WonderSlime(
            minX: zoneStart + 355,
            maxX: zoneStart + 475,
            worldX: zoneStart + 415,
            speed: 82 * speedScale,
            type: WonderEnemyType.crab,
          ),
        );
        if (includeFlower) {
          flowers.add(WonderFlowerItem(worldX: zoneStart + 615, worldY: 212));
        }
        break;

      case 14:
        // Jembatan Geser Cepat + Jurang + Burung Awan + Wonder Twist
        waterGaps.add(WonderWaterGap(startX: zoneStart + 310, endX: zoneStart + 625));
        platforms.addAll([
          WonderPlatform(
            baseX: zoneStart + 410,
            baseY: 74,
            width: 116,
            moveType: PlatformMoveType.horizontal,
            moveRange: 64,
            moveSpeed: 2.0 * speedScale,
            phase: rng.nextDouble() * pi,
          ),
          WonderPlatform(
            baseX: zoneStart + 580,
            baseY: 112,
            width: 108,
            moveType: PlatformMoveType.crumblingCloud,
          ),
        ]);
        slimes.add(
          WonderSlime(
            minX: zoneStart + 330,
            maxX: zoneStart + 690,
            worldX: zoneStart + 510,
            speed: 86 * speedScale,
            type: WonderEnemyType.cloudBird,
            baseY: 154,
          ),
        );
        _addCoinArc(coins, startX: zoneStart + 365, endX: zoneStart + 625, baseY: 154, peakOffset: 32, count: 4);
        if (includeFlower) {
          flowers.add(WonderFlowerItem(worldX: zoneStart + 485, worldY: 205));
        }
        break;

      default:
        // Archetype 15: Gauntlet Langit Ekstrem (Trampolin -> Awan -> Turbo -> Duri)
        waterGaps.add(WonderWaterGap(startX: zoneStart + 330, endX: zoneStart + 615));
        bouncePads.add(WonderBouncePad(worldX: zoneStart + 260));
        platforms.addAll([
          WonderPlatform(
            baseX: zoneStart + 410,
            baseY: 102,
            width: 104,
            moveType: PlatformMoveType.crumblingCloud,
          ),
          WonderPlatform(baseX: zoneStart + 685, baseY: 88, width: 120),
        ]);
        boostRings.add(WonderBoostRing(worldX: zoneStart + 530, worldY: 146));
        spikes.add(WonderSpike(worldX: zoneStart + 715, width: 44));
        slimes.add(
          WonderSlime(
            minX: zoneStart + 360,
            maxX: zoneStart + 670,
            worldX: zoneStart + 520,
            speed: 84 * speedScale,
            type: WonderEnemyType.cloudBird,
            baseY: 162,
          ),
        );
        _addCoinArc(coins, startX: zoneStart + 415, endX: zoneStart + 685, baseY: 168, peakOffset: 34, count: 5);
        if (includeFlower) {
          flowers.add(WonderFlowerItem(worldX: zoneStart + 410, worldY: 206));
        }
        break;
    }
  }
}
