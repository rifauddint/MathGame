import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/curriculum_registry.dart';
import '../models/curriculum.dart';
import '../models/progress.dart';
import '../models/question.dart';
import '../models/shop_catalog.dart';
import '../services/sound_service.dart';

class AppState extends ChangeNotifier {
  static const _settingsKey = 'math_island_settings_v1';
  static const _sessionsKey = 'math_island_sessions_v1';
  static const _stageStarsKey = 'math_island_stage_stars_v1';
  static const _wonderCoinsKey = 'math_island_wonder_coins_v1';
  static const _spentCoinsKey = 'math_island_spent_coins_v1';
  static const _ownedShopKey = 'math_island_owned_shop_v1';
  static const _equippedTrailKey = 'math_island_equipped_trail_v1';
  static const _equippedGearKey = 'math_island_equipped_gear_v1';
  static const _equippedPetKey = 'math_island_equipped_pet_v1';
  static const _equippedBadgeKey = 'math_island_equipped_badge_v1';
  static const _placedFurnitureKey = 'math_island_placed_furniture_v1';
  static const _roomThemeKey = 'math_island_room_theme_v1';
  static const _furniturePosKey = 'math_island_furniture_pos_v1';
  static const _dailyChestDateKey = 'math_island_daily_chest_date_v1';
  static const _mistakesKey = 'math_island_mistakes_v1';
  static const _timeAttackBestKey = 'math_island_time_attack_best_v1';
  static const _endlessBestKey = 'math_island_endless_best_v1';
  static const _meteorBestKey = 'math_island_meteor_best_v1';
  static const _stageCrystalsKey = 'math_island_stage_crystals_v1';

  GameSettings _settings = const GameSettings();
  List<SessionRecord> _sessions = [];

  /// Maps `"$topicId:$stageNumber"` -> best stars (1..3)
  Map<String, int> _stageStars = {};
  int _wonderCoins = 0;
  int _spentCoins = 0;
  Set<String> _ownedShopIds = {};
  String _equippedTrailId = 'none';
  String _equippedGearId = 'none';
  String _equippedPetId = 'none';
  String _equippedBadgeId = 'none';
  Set<String> _placedFurnitureIds = {};
  String _equippedRoomThemeId = 'theme_treehouse';
  Map<String, List<double>> _furniturePositions = {};
  String _dailyChestClaimedDate = '';
  List<MistakeRecord> _mistakes = [];
  int _timeAttackHighScore = 0;
  int _endlessBestDistance = 0;
  int _meteorBestScore = 0;
  Map<String, int> _stageCrystals = {};
  bool _loaded = false;

  GameSettings get settings => _settings;
  List<SessionRecord> get sessions => List.unmodifiable(_sessions);
  bool get isLoaded => _loaded;
  bool ownsShopItem(String id) => _ownedShopIds.contains(id);
  String get equippedGearId => _equippedGearId;
  String get equippedPetId => _equippedPetId;
  String get equippedBadgeId => _equippedBadgeId;
  Set<String> get placedFurnitureIds => Set.unmodifiable(_placedFurnitureIds);
  bool isFurniturePlaced(String id) => _placedFurnitureIds.contains(id);
  String get equippedRoomThemeId => _equippedRoomThemeId;
  Map<String, List<double>> get furniturePositions =>
      Map.unmodifiable(_furniturePositions);
  List<MistakeRecord> get mistakes => List.unmodifiable(_mistakes);

  String get _todayDateKey {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  bool get dailyChestClaimedToday => _dailyChestClaimedDate == _todayDateKey;
  bool get canClaimDailyChest =>
      todayQuestionsCount >= _settings.dailyGoalQuestions &&
      !dailyChestClaimedToday;

  GradeLevel get activeGrade =>
      CurriculumRegistry.getGrade(_settings.activeGradeId);

  List<MathTopic> get activeTopics {
    final all = activeGrade.topics;
    if (_settings.enabledTopicIds.isEmpty) return all;
    final filtered =
        all.where((t) => _settings.enabledTopicIds.contains(t.id)).toList();
    return filtered.isEmpty ? all : filtered;
  }

  bool isTopicEnabled(String topicId) {
    if (_settings.enabledTopicIds.isEmpty) return true;
    return _settings.enabledTopicIds.contains(topicId);
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final settingsRaw = prefs.getString(_settingsKey);
    if (settingsRaw != null) {
      try {
        _settings = GameSettings.fromJson(
          jsonDecode(settingsRaw) as Map<String, dynamic>,
        );
      } catch (_) {
        _settings = const GameSettings();
      }
    }

    final sessionsRaw = prefs.getString(_sessionsKey);
    if (sessionsRaw != null) {
      try {
        final decoded = jsonDecode(sessionsRaw) as List<dynamic>;
        _sessions = decoded
            .map((e) => SessionRecord.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _sessions = [];
      }
    }

    final starsRaw = prefs.getString(_stageStarsKey);
    if (starsRaw != null) {
      try {
        final decoded = jsonDecode(starsRaw) as Map<String, dynamic>;
        _stageStars = decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
      } catch (_) {
        _stageStars = {};
      }
    }

    SoundService.instance.enabled = _settings.soundEnabled;
    _wonderCoins = prefs.getInt(_wonderCoinsKey) ?? 0;
    _spentCoins = prefs.getInt(_spentCoinsKey) ?? 0;
    _ownedShopIds = Set<String>.from(prefs.getStringList(_ownedShopKey) ?? const []);
    _equippedTrailId = prefs.getString(_equippedTrailKey) ?? 'none';
    _equippedGearId = prefs.getString(_equippedGearKey) ?? 'none';
    _equippedPetId = prefs.getString(_equippedPetKey) ?? 'none';
    _equippedBadgeId = prefs.getString(_equippedBadgeKey) ?? 'none';
    _placedFurnitureIds =
        Set<String>.from(prefs.getStringList(_placedFurnitureKey) ?? const []);
    _equippedRoomThemeId = prefs.getString(_roomThemeKey) ?? 'theme_treehouse';
    final posRaw = prefs.getString(_furniturePosKey);
    if (posRaw != null) {
      try {
        final decoded = jsonDecode(posRaw) as Map<String, dynamic>;
        _furniturePositions = decoded.map(
          (k, v) => MapEntry(
            k,
            (v as List<dynamic>).map((n) => (n as num).toDouble()).toList(),
          ),
        );
      } catch (_) {
        _furniturePositions = {};
      }
    }
    _dailyChestClaimedDate = prefs.getString(_dailyChestDateKey) ?? '';
    final mistakesRaw = prefs.getString(_mistakesKey);
    if (mistakesRaw != null) {
      try {
        final list = jsonDecode(mistakesRaw) as List<dynamic>;
        _mistakes = list
            .map((e) => MistakeRecord.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _mistakes = [];
      }
    }
    _timeAttackHighScore = prefs.getInt(_timeAttackBestKey) ?? 0;
    _endlessBestDistance = prefs.getInt(_endlessBestKey) ?? 0;
    _meteorBestScore = prefs.getInt(_meteorBestKey) ?? 0;
    final crysRaw = prefs.getString(_stageCrystalsKey);
    if (crysRaw != null) {
      try {
        final decoded = jsonDecode(crysRaw) as Map<String, dynamic>;
        _stageCrystals = decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
      } catch (_) {
        _stageCrystals = {};
      }
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(_settings.toJson()));
    await prefs.setString(
      _sessionsKey,
      jsonEncode(_sessions.map((s) => s.toJson()).toList()),
    );
    await prefs.setString(_stageStarsKey, jsonEncode(_stageStars));
    await prefs.setInt(_wonderCoinsKey, _wonderCoins);
    await prefs.setInt(_spentCoinsKey, _spentCoins);
    await prefs.setStringList(_ownedShopKey, _ownedShopIds.toList());
    await prefs.setString(_equippedTrailKey, _equippedTrailId);
    await prefs.setString(_equippedGearKey, _equippedGearId);
    await prefs.setString(_equippedPetKey, _equippedPetId);
    await prefs.setString(_equippedBadgeKey, _equippedBadgeId);
    await prefs.setStringList(_placedFurnitureKey, _placedFurnitureIds.toList());
    await prefs.setString(_roomThemeKey, _equippedRoomThemeId);
    await prefs.setString(_furniturePosKey, jsonEncode(_furniturePositions));
    await prefs.setString(_dailyChestDateKey, _dailyChestClaimedDate);
    await prefs.setString(
      _mistakesKey,
      jsonEncode(_mistakes.map((m) => m.toJson()).toList()),
    );
    await prefs.setInt(_timeAttackBestKey, _timeAttackHighScore);
    await prefs.setInt(_endlessBestKey, _endlessBestDistance);
    await prefs.setInt(_meteorBestKey, _meteorBestScore);
    await prefs.setString(_stageCrystalsKey, jsonEncode(_stageCrystals));
  }

  // ---------------------------------------------------------------------------
  // Stage & Progress Queries
  // ---------------------------------------------------------------------------
  int getStageStars(String topicId, int stageNumber) {
    return _stageStars['$topicId:$stageNumber'] ?? 0;
  }

  int getTopicTotalStars(String topicId) {
    var total = 0;
    for (var s = 1; s <= 5; s++) {
      total += getStageStars(topicId, s);
    }
    return total;
  }

  int getNextStageForTopic(String topicId) {
    for (var s = 1; s <= 5; s++) {
      if (getStageStars(topicId, s) == 0) return s;
    }
    return 5;
  }

  int get totalStars =>
      _stageStars.values.fold(0, (sum, value) => sum + value);

  int get wonderCoins => _wonderCoins;
  int get spentCoins => _spentCoins;
  Set<String> get ownedShopIds => Set.unmodifiable(_ownedShopIds);
  String get equippedTrailId => _equippedTrailId;
  int get timeAttackHighScore => _timeAttackHighScore;
  int get endlessBestDistance => _endlessBestDistance;
  int get meteorBestScore => _meteorBestScore;
  int getStageCrystals(String topicId, int stageNumber) =>
      _stageCrystals['$topicId:$stageNumber'] ?? 0;
  int get totalCrystals => _stageCrystals.values.fold(0, (a, b) => a + b);

  int get totalCoins =>
      (totalStars * 25 + _sessions.length * 10 + _wonderCoins - _spentCoins)
          .clamp(0, 999999);

  int get totalQuestionsAnswered =>
      _sessions.fold(0, (sum, s) => sum + s.totalQuestions);

  int get totalCorrectAnswers =>
      _sessions.fold(0, (sum, s) => sum + s.correctAnswers);

  double get overallAccuracy => totalQuestionsAnswered == 0
      ? 0
      : (totalCorrectAnswers / totalQuestionsAnswered) * 100.0;

  int get totalStudyMinutes =>
      (_sessions.fold(0, (sum, s) => sum + s.durationSeconds) / 60).ceil();

  int get todayQuestionsCount {
    final now = DateTime.now();
    return _sessions
        .where((s) =>
            s.timestamp.year == now.year &&
            s.timestamp.month == now.month &&
            s.timestamp.day == now.day)
        .fold(0, (sum, s) => sum + s.totalQuestions);
  }

  int get currentStreakDays {
    if (_sessions.isEmpty) return 0;
    final days = _sessions
        .map((s) => DateTime(s.timestamp.year, s.timestamp.month, s.timestamp.day))
        .toSet();
    var streak = 0;
    var cursor = DateTime.now();
    cursor = DateTime(cursor.year, cursor.month, cursor.day);
    if (!days.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    while (days.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Returns list of (weekdayShort, questionCount) for the last 7 days.
  List<(String, int)> get last7DaysActivity {
    const names = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final result = <(String, int)>[];
    for (var i = 6; i >= 0; i--) {
      final d = today.subtract(Duration(days: i));
      final count = _sessions
          .where((s) =>
              s.timestamp.year == d.year &&
              s.timestamp.month == d.month &&
              s.timestamp.day == d.day)
          .fold(0, (sum, s) => sum + s.totalQuestions);
      result.add((names[d.weekday - 1], count));
    }
    return result;
  }

  List<TopicMastery> getActiveGradeMastery() {
    return activeGrade.topics.map((topic) {
      final topicSessions =
          _sessions.where((s) => s.topicId == topic.id).toList();
      final attempts =
          topicSessions.fold(0, (sum, s) => sum + s.totalQuestions);
      final correct =
          topicSessions.fold(0, (sum, s) => sum + s.correctAnswers);
      final seconds =
          topicSessions.fold(0, (sum, s) => sum + s.durationSeconds);
      return TopicMastery(
        topicId: topic.id,
        attempts: attempts,
        correct: correct,
        totalSeconds: seconds,
        bestStars: getTopicTotalStars(topic.id),
      );
    }).toList();
  }

  String get parentRecommendation {
    final mastery = getActiveGradeMastery();
    final attempted = mastery.where((m) => m.attempts > 0).toList();
    if (attempted.isEmpty) {
      return 'Anak belum menyelesaikan misi di ${activeGrade.name}. Ajak mulai dari Pulau pertama untuk melihat peta kekuatan belajarnya!';
    }
    attempted.sort((a, b) => a.accuracy.compareTo(b.accuracy));
    final weakest = attempted.first;
    final topic = CurriculumRegistry.findTopic(weakest.topicId);
    if (weakest.accuracy < 70 && topic != null) {
      return 'Fokus latihan disarankan pada "${topic.title}" (akurasi ${weakest.accuracy.toStringAsFixed(0)}%). Anda dapat menonaktifkan topik lain sementara di tab Pengaturan Materi.';
    }
    final unattempted = mastery.where((m) => m.attempts == 0).toList();
    if (unattempted.isNotEmpty) {
      final nextTopic = CurriculumRegistry.findTopic(unattempted.first.topicId);
      if (nextTopic != null) {
        return 'Hebat! Semua topik yang dicoba sudah kuat. Ajak anak menjelajahi "${nextTopic.islandName}" (${nextTopic.title}) berikutnya.';
      }
    }
    return 'Luar biasa! Penguasaan ${activeGrade.name} sangat baik (${overallAccuracy.toStringAsFixed(0)}%). Coba tingkatkan kesulitan ke mode Tantangan!';
  }

  List<BadgeItem> get badges {
    final perfectSessions =
        _sessions.where((s) => s.correctAnswers == s.totalQuestions && s.totalQuestions > 0).length;
    return [
      BadgeItem(
        id: 'first_bridge',
        title: 'Pembangun Jembatan',
        description: 'Selesaikan misi pertamamu di pulau',
        emoji: '🌉',
        unlocked: _sessions.isNotEmpty,
      ),
      BadgeItem(
        id: 'star_collector',
        title: 'Pemburu Bintang',
        description: 'Kumpulkan minimal 10 bintang',
        emoji: '⭐',
        unlocked: totalStars >= 10,
      ),
      BadgeItem(
        id: 'perfect_score',
        title: 'Otak Kristal',
        description: 'Jawab 100% benar dalam satu misi',
        emoji: '💎',
        unlocked: perfectSessions >= 1,
      ),
      BadgeItem(
        id: 'cube_master',
        title: 'Arsitek 3D',
        description: 'Raih 3 bintang di Pulau Kubus 3D',
        emoji: '🧊',
        unlocked: getTopicTotalStars('sd5_volume_3d') >= 3,
      ),
      BadgeItem(
        id: 'daily_hero',
        title: 'Juara Harian',
        description: 'Capai target soal harianmu',
        emoji: '🏆',
        unlocked: todayQuestionsCount >= _settings.dailyGoalQuestions,
      ),
      BadgeItem(
        id: 'math_explorer',
        title: 'Penjelajah Nusantara',
        description: 'Selesaikan 5 misi berbeda',
        emoji: '🧭',
        unlocked: _sessions.length >= 5,
      ),
      BadgeItem(
        id: 'wonder_collector',
        title: 'Kolektor Koin Wonder',
        description: 'Kumpulkan 30 koin bintang di Wonder 2.5D',
        emoji: '🌟',
        unlocked: _wonderCoins >= 30,
      ),
    ];
  }

  // ---------------------------------------------------------------------------
  // Mutations
  // ---------------------------------------------------------------------------
  Future<void> recordSession(
    SessionRecord record, {
    int wonderCoinsEarned = 0,
    int crystalsCollected = 0,
  }) async {
    _sessions.insert(0, record);
    _wonderCoins += wonderCoinsEarned;
    final key = '${record.topicId}:${record.stageNumber}';
    final prev = _stageStars[key] ?? 0;
    if (record.starsEarned > prev) {
      _stageStars[key] = record.starsEarned;
    }
    final prevCrys = _stageCrystals[key] ?? 0;
    if (crystalsCollected > prevCrys) {
      _stageCrystals[key] = crystalsCollected.clamp(0, 3);
    }
    notifyListeners();
    await _persist();
  }

  Future<void> updateSettings(GameSettings next) async {
    _settings = next;
    SoundService.instance.enabled = next.soundEnabled;
    notifyListeners();
    await _persist();
  }

  Future<void> setActiveGrade(String gradeId) async {
    _settings = _settings.copyWith(
      activeGradeId: gradeId,
      enabledTopicIds: const {},
    );
    notifyListeners();
    await _persist();
  }

  Future<void> toggleTopic(String topicId, bool enabled) async {
    final allIds = activeGrade.topics.map((t) => t.id).toSet();
    final current = _settings.enabledTopicIds.isEmpty
        ? Set<String>.from(allIds)
        : Set<String>.from(_settings.enabledTopicIds);
    if (enabled) {
      current.add(topicId);
    } else if (current.length > 1) {
      current.remove(topicId);
    }
    _settings = _settings.copyWith(
      enabledTopicIds: current.length == allIds.length ? const {} : current,
    );
    notifyListeners();
    await _persist();
  }

  Future<bool> purchaseShopItem(String itemId, int cost) async {
    final item = ShopCatalog.byId(itemId);
    if (_ownedShopIds.contains(itemId)) {
      await _equipByCategory(itemId, item?.category ?? ShopCategory.trail);
      return true;
    }
    if (totalCoins < cost) return false;
    _spentCoins += cost;
    _ownedShopIds.add(itemId);
    await _equipByCategory(itemId, item?.category ?? ShopCategory.trail);
    return true;
  }

  Future<void> _equipByCategory(String itemId, ShopCategory category) async {
    switch (category) {
      case ShopCategory.trail:
        _equippedTrailId = itemId;
        break;
      case ShopCategory.gear:
        _equippedGearId = itemId;
        break;
      case ShopCategory.pet:
        _equippedPetId = itemId;
        break;
      case ShopCategory.furniture:
        _placedFurnitureIds.add(itemId);
        break;
      case ShopCategory.badge:
        _equippedBadgeId = itemId;
        break;
      case ShopCategory.roomTheme:
        _equippedRoomThemeId = itemId;
        break;
    }
    notifyListeners();
    await _persist();
  }

  Future<void> equipRoomTheme(String themeId) async {
    if (themeId != 'theme_treehouse' && !_ownedShopIds.contains(themeId)) return;
    _equippedRoomThemeId = themeId;
    notifyListeners();
    await _persist();
  }

  Future<void> setFurniturePosition(String furnId, double nx, double ny) async {
    _furniturePositions[furnId] = [
      nx.clamp(0.08, 0.92),
      ny.clamp(0.76, 0.96),
    ];
    notifyListeners();
    await _persist();
  }

  Future<void> resetFurniturePositions() async {
    _furniturePositions = {};
    notifyListeners();
    await _persist();
  }

  Future<void> equipTrail(String trailId) async {
    if (trailId != 'none' && !_ownedShopIds.contains(trailId)) return;
    _equippedTrailId = trailId;
    notifyListeners();
    await _persist();
  }

  Future<void> equipGear(String gearId) async {
    if (gearId != 'none' && !_ownedShopIds.contains(gearId)) return;
    _equippedGearId = gearId;
    notifyListeners();
    await _persist();
  }

  Future<void> equipPet(String petId) async {
    if (petId != 'none' && !_ownedShopIds.contains(petId)) return;
    _equippedPetId = petId;
    notifyListeners();
    await _persist();
  }

  Future<void> equipBadge(String badgeId) async {
    if (badgeId != 'none' && !_ownedShopIds.contains(badgeId)) return;
    _equippedBadgeId = badgeId;
    notifyListeners();
    await _persist();
  }

  Future<void> toggleFurniturePlaced(String furnId) async {
    if (!_ownedShopIds.contains(furnId)) return;
    if (_placedFurnitureIds.contains(furnId)) {
      _placedFurnitureIds.remove(furnId);
    } else {
      _placedFurnitureIds.add(furnId);
    }
    notifyListeners();
    await _persist();
  }

  Future<int> claimDailyChest() async {
    if (!canClaimDailyChest) return 0;
    const reward = 35;
    _dailyChestClaimedDate = _todayDateKey;
    _wonderCoins += reward;
    notifyListeners();
    await _persist();
    return reward;
  }

  Future<void> recordMistake(MathQuestion q, {required String topicTitle}) async {
    // Avoid duplicates by prompt
    _mistakes.removeWhere((m) => m.prompt == q.prompt);
    _mistakes.insert(
      0,
      MistakeRecord(
        id: q.id,
        topicId: q.topicId,
        topicTitle: topicTitle,
        prompt: q.prompt,
        options: List<String>.from(q.options),
        correctIndex: q.correctIndex,
        hint: q.hint,
        explanation: q.explanation,
      ),
    );
    if (_mistakes.length > 15) {
      _mistakes = _mistakes.sublist(0, 15);
    }
    notifyListeners();
    await _persist();
  }

  Future<void> resolveMistake(String prompt, {int coinsReward = 8}) async {
    final before = _mistakes.length;
    _mistakes.removeWhere((m) => m.prompt == prompt);
    if (_mistakes.length != before) {
      _wonderCoins += coinsReward;
      notifyListeners();
      await _persist();
    }
  }

  Future<void> recordTimeAttack({
    required int score,
    required int coinsEarned,
  }) async {
    if (score > _timeAttackHighScore) {
      _timeAttackHighScore = score;
    }
    _wonderCoins += coinsEarned;
    notifyListeners();
    await _persist();
  }

  Future<void> recordEndlessRun({
    required int distance,
    required int coinsEarned,
  }) async {
    if (distance > _endlessBestDistance) {
      _endlessBestDistance = distance;
    }
    _wonderCoins += coinsEarned;
    notifyListeners();
    await _persist();
  }

  Future<void> recordMeteorCatcher({
    required int score,
    required int coinsEarned,
  }) async {
    if (score > _meteorBestScore) {
      _meteorBestScore = score;
    }
    _wonderCoins += coinsEarned;
    notifyListeners();
    await _persist();
  }

  Future<void> resetProgress() async {
    _sessions = [];
    _stageStars = {};
    _wonderCoins = 0;
    _spentCoins = 0;
    _ownedShopIds = {};
    _equippedTrailId = 'none';
    _equippedGearId = 'none';
    _equippedPetId = 'none';
    _equippedBadgeId = 'none';
    _placedFurnitureIds = {};
    _equippedRoomThemeId = 'theme_treehouse';
    _furniturePositions = {};
    _dailyChestClaimedDate = '';
    _mistakes = [];
    _timeAttackHighScore = 0;
    _endlessBestDistance = 0;
    _meteorBestScore = 0;
    _stageCrystals = {};
    notifyListeners();
    await _persist();
  }
}
