import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:math_island/data/curriculum_registry.dart';
import 'package:math_island/data/question_generator.dart';
import 'package:math_island/main.dart';
import 'package:math_island/models/curriculum.dart';
import 'package:math_island/models/progress.dart';
import 'package:math_island/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Default curriculum is Kelas 5 SD with 6 core topics', () async {
    final state = AppState();
    await state.load();

    expect(state.settings.activeGradeId, 'sd_5');
    expect(state.activeGrade.name, 'Kelas 5 SD');
    expect(state.activeTopics.length, 6);
  });

  test('QuestionGenerator generates valid questions for every grade and topic', () {
    final generator = QuestionGenerator(random: Random(42));
    for (final grade in CurriculumRegistry.grades) {
      for (final topic in grade.topics) {
        for (final diff in DifficultyLevel.values) {
          final qs = generator.generateStage(
            topicId: topic.id,
            difficulty: diff,
            count: 6,
          );
          expect(qs.length, 6);
          for (final q in qs) {
            expect(q.options.length, 4);
            expect(q.options.toSet().length, 4, reason: 'Duplicate options in ${q.id}');
            expect(q.correctIndex, inInclusiveRange(0, 3));
            expect(q.prompt.isNotEmpty, isTrue);
            expect(q.hint.isNotEmpty, isTrue);
          }
        }
      }
    }
  });

  test('AppState tracks session analytics, grade switching, and topic toggles', () async {
    final state = AppState();
    await state.load();

    await state.recordSession(
      SessionRecord(
        id: 's1',
        timestamp: DateTime.now(),
        gradeId: 'sd_5',
        topicId: 'sd5_volume_3d',
        stageNumber: 1,
        totalQuestions: 5,
        correctAnswers: 4,
        durationSeconds: 45,
        starsEarned: 2,
        hintsUsed: 1,
      ),
    );

    expect(state.totalQuestionsAnswered, 5);
    expect(state.totalCorrectAnswers, 4);
    expect(state.overallAccuracy, 80.0);
    expect(state.getStageStars('sd5_volume_3d', 1), 2);

    await state.toggleTopic('sd5_skala_data', false);
    expect(state.activeTopics.length, 5);

    await state.setActiveGrade('sd_6');
    expect(state.activeGrade.name, 'Kelas 6 SD');
    expect(state.activeTopics.length, 3);
  });

  testWidgets('HomeWorldScreen renders Child Mode and opens Parent Mode with PIN',
      (WidgetTester tester) async {
    final state = AppState();
    await state.load();

    await tester.pumpWidget(MathIslandApp(appState: state));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Kelas 5 SD'), findsOneWidget);
    expect(find.text('Orang Tua'), findsOneWidget);
    expect(find.text('Misi Harian'), findsOneWidget);

    // Open Parent Mode PIN dialog
    await tester.tap(find.text('Orang Tua'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Mode Orang Tua'), findsOneWidget);

    // Enter default PIN 1234
    for (final d in ['1', '2', '3', '4']) {
      await tester.tap(find.text(d));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Laporan Belajar'), findsOneWidget);
    expect(find.text('Atur Kelas & Materi'), findsOneWidget);
  });

  testWidgets('Wonder 2.5D mode launches from HomeWorldScreen with arcade controls',
      (WidgetTester tester) async {
    final state = AppState();
    await state.load();

    await tester.pumpWidget(MathIslandApp(appState: state));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Wonder 2.5D'), findsOneWidget);
    await tester.tap(find.text('Wonder 2.5D'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    expect(find.text('LOMPAT'), findsOneWidget);
  });

  testWidgets('Profile dialog lets child switch Math Character and save name',
      (WidgetTester tester) async {
    final state = AppState();
    await state.load();

    await tester.pumpWidget(MathIslandApp(appState: state));
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('Petualang'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Profil & Pilih Karakter'), findsOneWidget);
    await tester.tap(find.text('Robo-Pi'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Simpan Profil'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(state.settings.avatarIndex, 2);
  });

  testWidgets('Scratchpad opens from GameplayScreen (non-game) with drawing tools',
      (WidgetTester tester) async {
    final state = AppState();
    await state.load();

    await tester.pumpWidget(MathIslandApp(appState: state));
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('Jembatan Lv 1'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Coretan'), findsOneWidget);
    await tester.tap(find.text('Coretan'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Papan Coret-Coret'), findsOneWidget);
    expect(find.text('Hapus'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);
  });

  test('AppState persists Wonder coins and unlocks Wonder Collector badge', () async {
    final state = AppState();
    await state.load();

    await state.recordSession(
      SessionRecord(
        id: 'w1',
        timestamp: DateTime.now(),
        gradeId: 'sd_5',
        topicId: 'sd5_pecahan_desimal',
        stageNumber: 5,
        totalQuestions: 5,
        correctAnswers: 5,
        durationSeconds: 60,
        starsEarned: 3,
        hintsUsed: 0,
      ),
      wonderCoinsEarned: 35,
    );

    expect(state.wonderCoins, 35);
    expect(
      state.badges.firstWhere((b) => b.id == 'wonder_collector').unlocked,
      isTrue,
    );
  });

  test('AppState Coin Shop purchases/equips trails and persists Time Attack high score', () async {
    final state = AppState();
    await state.load();

    // Give coins via Time Attack
    await state.recordTimeAttack(score: 120, coinsEarned: 50);
    expect(state.timeAttackHighScore, 120);
    expect(state.totalCoins, greaterThanOrEqualTo(50));

    // Purchase a 40-coin trail
    final bought = await state.purchaseShopItem('star_trail', 40);
    expect(bought, isTrue);
    expect(state.ownsShopItem('star_trail'), isTrue);
    expect(state.equippedTrailId, 'star_trail');

    // Cannot buy expensive item without enough coins
    final failed = await state.purchaseShopItem('crown_aura', 150);
    expect(failed, isFalse);

    // Unequip works
    await state.equipTrail('none');
    expect(state.equippedTrailId, 'none');

    // Lower score does not overwrite high score
    await state.recordTimeAttack(score: 80, coinsEarned: 16);
    expect(state.timeAttackHighScore, 120);
  });

  testWidgets('HomeWorldScreen launches 60s Time Attack mode (Kilat 60d)',
      (WidgetTester tester) async {
    final state = AppState();
    await state.load();

    await tester.pumpWidget(MathIslandApp(appState: state));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('⚡ Kilat 60d'), findsOneWidget);
    await tester.tap(find.text('⚡ Kilat 60d'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('60d'), findsOneWidget);
    expect(find.text('Skor: 0'), findsOneWidget);
  });

  test('AppState v3: Gear, Pet, Furniture, Wonder Badge, Daily Chest & Mistake Review', () async {
    final state = AppState();
    await state.load();

    // Seed coins & complete daily goal (10 questions)
    await state.recordSession(
      SessionRecord(
        id: 'daily_1',
        timestamp: DateTime.now(),
        gradeId: 'sd_5',
        topicId: 'sd5_pecahan_desimal',
        stageNumber: 1,
        totalQuestions: 10,
        correctAnswers: 9,
        durationSeconds: 90,
        starsEarned: 3,
        hintsUsed: 0,
      ),
      wonderCoinsEarned: 400,
    );

    // 1. Daily Quest Chest
    expect(state.canClaimDailyChest, isTrue);
    final reward = await state.claimDailyChest();
    expect(reward, 35);
    expect(state.canClaimDailyChest, isFalse);

    // 2. Multi-category purchases (Gear, Pet, Furniture, Badge)
    expect(await state.purchaseShopItem('gear_pirate_hat', 45), isTrue);
    expect(state.equippedGearId, 'gear_pirate_hat');

    expect(await state.purchaseShopItem('pet_island_cat', 70), isTrue);
    expect(state.equippedPetId, 'pet_island_cat');

    expect(await state.purchaseShopItem('furn_hammock', 60), isTrue);
    expect(state.isFurniturePlaced('furn_hammock'), isTrue);
    await state.toggleFurniturePlaced('furn_hammock');
    expect(state.isFurniturePlaced('furn_hammock'), isFalse);

    expect(await state.purchaseShopItem('badge_parachute', 55), isTrue);
    expect(state.equippedBadgeId, 'badge_parachute');

    // 3. Smart Mistake Review
    final q = QuestionGenerator(random: Random(9)).generateStage(
      topicId: 'sd5_pecahan_desimal',
      difficulty: DifficultyLevel.sedang,
      count: 1,
    ).first;
    await state.recordMistake(q, topicTitle: 'Pecahan & Desimal');
    expect(state.mistakes.length, 1);
    final coinsBefore = state.totalCoins;
    await state.resolveMistake(q.prompt, coinsReward: 8);
    expect(state.mistakes, isEmpty);
    expect(state.totalCoins, coinsBefore + 8);
  });

  testWidgets('HomeWorldScreen opens My Room (Rumahku) and 2-Player Duel (Duel 2P)',
      (WidgetTester tester) async {
    final state = AppState();
    await state.load();

    await tester.pumpWidget(MathIslandApp(appState: state));
    await tester.pump(const Duration(milliseconds: 200));

    // Open My Room
    expect(find.text('🏡 Rumahku'), findsOneWidget);
    await tester.tap(find.text('🏡 Rumahku'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Dekorasi Rumah Pohon'), findsOneWidget);

    // Back to Home -> Open 2-Player Duel
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('⚔️ Duel 2P'), findsOneWidget);
    await tester.tap(find.text('⚔️ Duel 2P'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Pemain 1'), findsOneWidget);
    expect(find.text('Pemain 2'), findsOneWidget);
  });

  test('AppState v4: Endless Run, Meteor Catcher, Crystals & Room Themes persist', () async {
    final state = AppState();
    await state.load();

    await state.recordEndlessRun(distance: 245, coinsEarned: 25);
    expect(state.endlessBestDistance, 245);

    await state.recordMeteorCatcher(score: 180, coinsEarned: 22);
    expect(state.meteorBestScore, 180);

    await state.recordSession(
      SessionRecord(
        id: 'crys_1',
        timestamp: DateTime.now(),
        gradeId: 'sd_5',
        topicId: 'sd5_pecahan_desimal',
        stageNumber: 2,
        totalQuestions: 5,
        correctAnswers: 5,
        durationSeconds: 50,
        starsEarned: 3,
        hintsUsed: 0,
      ),
      wonderCoinsEarned: 120,
      crystalsCollected: 3,
    );
    expect(state.getStageCrystals('sd5_pecahan_desimal', 2), 3);
    expect(state.totalCrystals, 3);

    expect(await state.purchaseShopItem('theme_pirate', 90), isTrue);
    expect(state.equippedRoomThemeId, 'theme_pirate');
    await state.setFurniturePosition('furn_hammock', 0.3, 0.9);
    expect(state.furniturePositions['furn_hammock'], [0.3, 0.9]);
  });

  testWidgets('HomeWorldScreen launches Endless Sky Run and Meteor Catcher',
      (WidgetTester tester) async {
    final state = AppState();
    await state.load();

    await tester.pumpWidget(MathIslandApp(appState: state));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('🏃 Sky Run'), findsOneWidget);
    await tester.tap(find.text('🏃 Sky Run'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);

    // Pop back -> open Meteor Catcher
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('☄️ Meteor'), findsOneWidget);
    await tester.tap(find.text('☄️ Meteor'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('Skor:'), findsOneWidget);
  });
}
