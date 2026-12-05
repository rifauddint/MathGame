import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:math_island/data/question_generator.dart';
import 'package:math_island/game/wonder_level_builder.dart';
import 'package:math_island/models/curriculum.dart';
import 'package:math_island/widgets/wonder_world_painter.dart';

/// Simulates a 60 Hz jump using WonderPhysicsConfig to measure real apex & timings.
({double apex, double riseTime, double fallTime}) simulateJump({
  int? releaseAfterTicks,
}) {
  const dt = 1.0 / 60.0;
  double y = 0;
  double vy = WonderPhysicsConfig.jumpVelocity;
  double apex = 0;
  double riseTime = 0;
  double totalTime = 0;
  bool held = true;

  for (int tick = 1; tick <= 180; tick++) {
    if (releaseAfterTicks != null && tick == releaseAfterTicks) {
      held = false;
      if (vy > 220) {
        vy *= WonderPhysicsConfig.shortHopCutMultiplier;
      }
    }

    final atApex = vy.abs() < 95 && held;
    double g = vy >= 0
        ? WonderPhysicsConfig.riseGravity
        : WonderPhysicsConfig.fallGravity;
    if (atApex) g *= WonderPhysicsConfig.apexGravityFactor;

    vy = (vy - g * dt).clamp(WonderPhysicsConfig.terminalFallSpeed, 1100.0);
    y += vy * dt;
    totalTime += dt;

    if (y > apex) {
      apex = y;
      riseTime = totalTime;
    }
    if (y <= 0 && tick > 2) {
      break;
    }
  }

  return (apex: apex, riseTime: riseTime, fallTime: totalTime - riseTime);
}

void main() {
  test('Platformer jump feel meets Mario-Wonder targets (apex, fall gravity, short hop)', () {
    final full = simulateJump();
    final shortHop = simulateJump(releaseAfterTicks: 4);

    // Measured apex should sit cleanly around 150-175 px
    expect(full.apex, inInclusiveRange(145.0, 178.0));
    // Snappy rise time (0.35 - 0.58 s)
    expect(full.riseTime, inInclusiveRange(0.35, 0.58));
    // Asymmetric fall gravity: falling must feel crisper (faster) than rising
    expect(full.fallTime, lessThan(full.riseTime));
    // Variable jump height: tapping early should be noticeably lower (< 72% of full)
    expect(shortHop.apex, lessThan(full.apex * 0.72));
    expect(shortHop.apex, greaterThan(full.apex * 0.28));
  });

  test('Every Wonder 2.5D answer block is reachable with clean walking headroom & zero overlap', () {
    final fullJump = simulateJump();
    final questions = QuestionGenerator(random: Random(7)).generateStage(
      topicId: 'sd5_kecepatan_debit',
      difficulty: DifficultyLevel.sedang,
      count: 6, // Covers all 3 zone patterns twice
    );
    final level = WonderLevelBuilder.build(questions);

    expect(level.blocks.length, questions.length * 4);
    expect(level.platforms.length, greaterThanOrEqualTo(questions.length * 2));

    // 1. Check no two answer blocks overlap horizontally
    for (int i = 0; i < level.blocks.length; i++) {
      for (int j = i + 1; j < level.blocks.length; j++) {
        final a = level.blocks[i];
        final b = level.blocks[j];
        final minGap = (a.width + b.width) / 2 + 10;
        expect(
          (a.worldX - b.worldX).abs(),
          greaterThanOrEqualTo(minGap),
          reason: 'Blocks ${a.zoneIndex}:${a.optionIndex} and ${b.zoneIndex}:${b.optionIndex} overlap',
        );
      }
    }

    // 2. Check every answer block has proper walking headroom AND is 100% reachable
    for (final block in level.blocks) {
      final blockBottom = block.worldY - block.height / 2;

      // Find highest supporting surface that reaches under this block's X
      double supportY = 0.0;
      for (final p in level.platforms) {
        final minReachX = p.baseX -
            (p.moveType == PlatformMoveType.horizontal ? p.moveRange : 0) -
            p.width / 2;
        final maxReachX = p.baseX +
            (p.moveType == PlatformMoveType.horizontal ? p.moveRange : 0) +
            p.width / 2;
        if (block.worldX >= minReachX && block.worldX <= maxReachX) {
          final platTop = p.baseY +
              (p.moveType == PlatformMoveType.vertical ? p.moveRange : 0);
          if (platTop < blockBottom - 20 && platTop > supportY) {
            supportY = platTop;
          }
        }
      }

      final standingHeadY = supportY + WonderPhysicsConfig.heroHeadHeight;
      final walkingHeadroom = blockBottom - standingHeadY;
      final maxJumpHeadReach = standingHeadY + fullJump.apex;

      // Must have >= 38 px headroom above hero's head when standing beneath
      expect(
        walkingHeadroom,
        greaterThanOrEqualTo(38.0),
        reason: 'Block ${block.zoneIndex}:${block.optionIndex} is too low (headroom=$walkingHeadroom)',
      );
      // Must be comfortably reachable (at least 20 px margin below jump apex)
      expect(
        blockBottom,
        lessThanOrEqualTo(maxJumpHeadReach - 20.0),
        reason: 'Block ${block.zoneIndex}:${block.optionIndex} is unreachable (bottom=$blockBottom, reach=$maxJumpHeadReach)',
      );
    }
  });

  test('Every floating platform in Wonder 2.5D is climbable within measured jump reach', () {
    final fullJump = simulateJump();
    final questions = QuestionGenerator(random: Random(99)).generateStage(
      topicId: 'sd5_keliling_luas',
      difficulty: DifficultyLevel.mudah,
      count: 6,
    );
    final level = WonderLevelBuilder.build(questions);

    for (final p in level.platforms) {
      final lowestTop = p.baseY -
          (p.moveType == PlatformMoveType.vertical ? p.moveRange : 0);
      // Either reachable directly from ground (with >= 25 px safety margin)
      expect(
        lowestTop,
        lessThanOrEqualTo(fullJump.apex - 25.0),
        reason: 'Platform at x=${p.baseX}, y=$lowestTop is too high to climb from ground (apex=${fullJump.apex})',
      );
    }
  });

  test('All 5 stage levels have distinct biomes, dynamic mechanics, and clean Answer Arenas', () {
    final fullJump = simulateJump();
    final seenBiomes = <String>{};

    for (int stage = 1; stage <= 5; stage++) {
      final questions = QuestionGenerator(random: Random(stage * 17)).generateStage(
        topicId: 'sd5_pecahan_desimal',
        difficulty: DifficultyLevel.sedang,
        count: 5,
      );
      final level = WonderLevelBuilder.build(questions, stageNumber: stage);
      seenBiomes.add(level.biome.name);

      // Safe spawn runway: no bounce pad, slime, or boost ring within 100 px of hero spawn (x=90)
      for (final pad in level.bouncePads) {
        expect(
          (pad.worldX - WonderPhysicsConfig.heroSpawnX).abs(),
          greaterThanOrEqualTo(100.0),
          reason: 'Stage $stage has bounce pad too close to hero spawn!',
        );
      }
      for (final s in level.slimes) {
        expect(s.minX, greaterThanOrEqualTo(WonderPhysicsConfig.heroSpawnX + 100.0));
      }
      // Generous parkour distance before each Answer Arena
      expect(WonderPhysicsConfig.answerArenaOffsetX, greaterThanOrEqualTo(800.0));

      // Every stage must include crumbling clouds and sky boost rings across its 5 zones
      expect(
        level.platforms.any((p) => p.moveType == PlatformMoveType.crumblingCloud),
        isTrue,
        reason: 'Stage $stage should feature crumbling cloud platforms',
      );
      expect(
        level.boostRings.isNotEmpty,
        isTrue,
        reason: 'Stage $stage should feature sky boost rings',
      );

      // Every platform in every stage must be climbable
      for (final p in level.platforms) {
        final lowestTop = p.baseY -
            (p.moveType == PlatformMoveType.vertical ? p.moveRange : 0);
        expect(lowestTop, lessThanOrEqualTo(fullJump.apex - 25.0));
      }

      // Every Answer Arena must remain 100% free of moving hazards, slimes, bounce pads & boost rings
      for (int z = 0; z < questions.length; z++) {
        final arenaStart = level.arenaStartXs[z];
        final arenaEnd = level.gatePositions[z];

        for (final p in level.platforms) {
          if (p.moveType == PlatformMoveType.staticLedge) continue;
          final maxX = p.baseX +
              (p.moveType == PlatformMoveType.horizontal ? p.moveRange : 0) +
              p.width / 2;
          final minX = p.baseX -
              (p.moveType == PlatformMoveType.horizontal ? p.moveRange : 0) -
              p.width / 2;
          expect(maxX > arenaStart && minX < arenaEnd, isFalse);
        }
        for (final s in level.slimes) {
          expect(s.maxX > arenaStart && s.minX < arenaEnd, isFalse);
        }
        for (final pad in level.bouncePads) {
          expect(pad.worldX >= arenaStart && pad.worldX <= arenaEnd, isFalse);
        }
        for (final ring in level.boostRings) {
          expect(ring.worldX >= arenaStart && ring.worldX <= arenaEnd, isFalse);
        }
      }
    }

    // All 5 stages must have 5 unique biome themes
    expect(seenBiomes.length, 5);
  });
}
