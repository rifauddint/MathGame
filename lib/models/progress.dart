import 'curriculum.dart';

class GameSettings {
  const GameSettings({
    this.activeGradeId = 'sd_5',
    this.enabledTopicIds = const {},
    this.difficulty = DifficultyLevel.sedang,
    this.questionsPerStage = 5,
    this.dailyGoalQuestions = 10,
    this.parentPin = '1234',
    this.childName = 'Petualang',
    this.avatarIndex = 0,
    this.soundEnabled = true,
    this.useJoystick = true,
  });

  final String activeGradeId;

  /// If empty, all topics in the active grade are enabled.
  final Set<String> enabledTopicIds;
  final DifficultyLevel difficulty;
  final int questionsPerStage;
  final int dailyGoalQuestions;
  final String parentPin;
  final String childName;
  final int avatarIndex;
  final bool soundEnabled;
  final bool useJoystick;

  GameSettings copyWith({
    String? activeGradeId,
    Set<String>? enabledTopicIds,
    DifficultyLevel? difficulty,
    int? questionsPerStage,
    int? dailyGoalQuestions,
    String? parentPin,
    String? childName,
    int? avatarIndex,
    bool? soundEnabled,
    bool? useJoystick,
  }) {
    return GameSettings(
      activeGradeId: activeGradeId ?? this.activeGradeId,
      enabledTopicIds: enabledTopicIds ?? this.enabledTopicIds,
      difficulty: difficulty ?? this.difficulty,
      questionsPerStage: questionsPerStage ?? this.questionsPerStage,
      dailyGoalQuestions: dailyGoalQuestions ?? this.dailyGoalQuestions,
      parentPin: parentPin ?? this.parentPin,
      childName: childName ?? this.childName,
      avatarIndex: avatarIndex ?? this.avatarIndex,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      useJoystick: useJoystick ?? this.useJoystick,
    );
  }

  Map<String, dynamic> toJson() => {
        'activeGradeId': activeGradeId,
        'enabledTopicIds': enabledTopicIds.toList(),
        'difficulty': difficulty.name,
        'questionsPerStage': questionsPerStage,
        'dailyGoalQuestions': dailyGoalQuestions,
        'parentPin': parentPin,
        'childName': childName,
        'avatarIndex': avatarIndex,
        'soundEnabled': soundEnabled,
        'useJoystick': useJoystick,
      };

  factory GameSettings.fromJson(Map<String, dynamic> json) {
    final diffName = json['difficulty'] as String? ?? DifficultyLevel.sedang.name;
    final diff = DifficultyLevel.values.firstWhere(
      (d) => d.name == diffName,
      orElse: () => DifficultyLevel.sedang,
    );
    return GameSettings(
      activeGradeId: json['activeGradeId'] as String? ?? 'sd_5',
      enabledTopicIds: Set<String>.from(
        (json['enabledTopicIds'] as List<dynamic>? ?? const []).map((e) => e.toString()),
      ),
      difficulty: diff,
      questionsPerStage: json['questionsPerStage'] as int? ?? 5,
      dailyGoalQuestions: json['dailyGoalQuestions'] as int? ?? 10,
      parentPin: json['parentPin'] as String? ?? '1234',
      childName: json['childName'] as String? ?? 'Petualang',
      avatarIndex: json['avatarIndex'] as int? ?? 0,
      soundEnabled: json['soundEnabled'] as bool? ?? true,
      useJoystick: json['useJoystick'] as bool? ?? true,
    );
  }
}

class SessionRecord {
  const SessionRecord({
    required this.id,
    required this.timestamp,
    required this.gradeId,
    required this.topicId,
    required this.stageNumber,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.durationSeconds,
    required this.starsEarned,
    required this.hintsUsed,
  });

  final String id;
  final DateTime timestamp;
  final String gradeId;
  final String topicId;
  final int stageNumber;
  final int totalQuestions;
  final int correctAnswers;
  final int durationSeconds;
  final int starsEarned;
  final int hintsUsed;

  double get accuracy =>
      totalQuestions == 0 ? 0 : (correctAnswers / totalQuestions) * 100.0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'gradeId': gradeId,
        'topicId': topicId,
        'stageNumber': stageNumber,
        'totalQuestions': totalQuestions,
        'correctAnswers': correctAnswers,
        'durationSeconds': durationSeconds,
        'starsEarned': starsEarned,
        'hintsUsed': hintsUsed,
      };

  factory SessionRecord.fromJson(Map<String, dynamic> json) {
    return SessionRecord(
      id: json['id'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      gradeId: json['gradeId'] as String,
      topicId: json['topicId'] as String,
      stageNumber: json['stageNumber'] as int? ?? 1,
      totalQuestions: json['totalQuestions'] as int? ?? 0,
      correctAnswers: json['correctAnswers'] as int? ?? 0,
      durationSeconds: json['durationSeconds'] as int? ?? 0,
      starsEarned: json['starsEarned'] as int? ?? 0,
      hintsUsed: json['hintsUsed'] as int? ?? 0,
    );
  }
}

class TopicMastery {
  const TopicMastery({
    required this.topicId,
    required this.attempts,
    required this.correct,
    required this.totalSeconds,
    required this.bestStars,
  });

  final String topicId;
  final int attempts;
  final int correct;
  final int totalSeconds;
  final int bestStars;

  double get accuracy => attempts == 0 ? 0 : (correct / attempts) * 100.0;
  double get avgSecondsPerQuestion =>
      attempts == 0 ? 0 : totalSeconds / attempts;

  String get statusLabel {
    if (attempts == 0) return 'Belum Dicoba';
    if (accuracy >= 80) return 'Kuat';
    if (accuracy >= 60) return 'Berkembang';
    return 'Perlu Latihan';
  }
}

class BadgeItem {
  const BadgeItem({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    required this.unlocked,
  });

  final String id;
  final String title;
  final String description;
  final String emoji;
  final bool unlocked;
}
