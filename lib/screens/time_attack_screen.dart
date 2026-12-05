import 'dart:async';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../data/question_generator.dart';
import '../models/curriculum.dart';
import '../models/question.dart';
import '../services/sound_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/math_scratchpad_sheet.dart';
import '../widgets/math_visual_widget.dart';

/// 60-Second Rapid-Fire Time Attack Arcade Mode (Mode Latihan Kilat).
class TimeAttackScreen extends StatefulWidget {
  const TimeAttackScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<TimeAttackScreen> createState() => _TimeAttackScreenState();
}

class _TimeAttackScreenState extends State<TimeAttackScreen> {
  static const int _initialSeconds = 60;

  final Random _rng = Random();
  final QuestionGenerator _generator = QuestionGenerator();
  final List<ScratchStroke> _scratchStrokes = [];

  Timer? _timer;
  int _secondsLeft = _initialSeconds;
  int _score = 0;
  int _correctCount = 0;
  int _totalAnswered = 0;
  int _streak = 0;
  int _bestStreak = 0;
  int _coinsAwarded = 0;
  bool _isNewHighScore = false;
  bool _finished = false;
  bool _lockingAnswer = false;
  int? _selectedIndex;
  String? _bonusFlash;

  late MathTopic _currentTopic;
  late MathQuestion _currentQuestion;

  @override
  void initState() {
    super.initState();
    _nextQuestion();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _finished) {
        t.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        setState(() => _secondsLeft = 0);
        t.cancel();
        _finishRun();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _nextQuestion() {
    final topics = widget.appState.activeTopics;
    _currentTopic = topics[_rng.nextInt(topics.length)];
    final batch = _generator.generateStage(
      topicId: _currentTopic.id,
      difficulty: widget.appState.settings.difficulty,
      count: 1,
    );
    _currentQuestion = batch.first;
    _selectedIndex = null;
    _lockingAnswer = false;
    _scratchStrokes.clear();
  }

  int get _comboMultiplier {
    if (_streak >= 6) return 3;
    if (_streak >= 3) return 2;
    return 1;
  }

  void _onSelectOption(int idx) {
    if (_finished || _lockingAnswer) return;
    final isCorrect = idx == _currentQuestion.correctIndex;
    setState(() {
      _selectedIndex = idx;
      _lockingAnswer = true;
      _totalAnswered++;
      if (isCorrect) {
        _correctCount++;
        _streak++;
        if (_streak > _bestStreak) _bestStreak = _streak;
        final points = 10 * _comboMultiplier;
        _score += points;
        if (_streak % 3 == 0) {
          _secondsLeft = min(99, _secondsLeft + 2);
          _bonusFlash = '🔥 COMBO ${_streak}x • +2 DETIK!';
          SoundService.instance.playBoost();
        } else {
          _bonusFlash = '+$points Poin';
          SoundService.instance.playCorrect();
        }
        HapticFeedback.lightImpact();
      } else {
        _streak = 0;
        _bonusFlash = null;
        SoundService.instance.playWrong();
        HapticFeedback.selectionClick();
      }
    });

    Future.delayed(Duration(milliseconds: isCorrect ? 280 : 620), () {
      if (!mounted || _finished) return;
      setState(() {
        _nextQuestion();
      });
    });
  }

  Future<void> _finishRun() async {
    if (_finished) return;
    final prevHigh = widget.appState.timeAttackHighScore;
    final coins = _correctCount == 0 ? 0 : max(5, _score ~/ 5);
    setState(() {
      _finished = true;
      _coinsAwarded = coins;
      _isNewHighScore = _score > prevHigh && _score > 0;
    });
    SoundService.instance.playVictory();
    await widget.appState.recordTimeAttack(
      score: _score,
      coinsEarned: coins,
    );
  }

  void _restartRun() {
    SoundService.instance.playTap();
    setState(() {
      _secondsLeft = _initialSeconds;
      _score = 0;
      _correctCount = 0;
      _totalAnswered = 0;
      _streak = 0;
      _bestStreak = 0;
      _coinsAwarded = 0;
      _isNewHighScore = false;
      _finished = false;
      _bonusFlash = null;
      _nextQuestion();
    });
    _startTimer();
  }

  void _openScratchpad() {
    SoundService.instance.playTap();
    MathScratchpadSheet.show(
      context,
      strokes: _scratchStrokes,
      questionPrompt: _currentQuestion.prompt,
      accentColor: _currentTopic.primaryColor,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isUrgent = _secondsLeft <= 10 && !_finished;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isUrgent
                ? const [Color(0xFF991B1B), Color(0xFFEA580C)]
                : const [Color(0xFF1E1B4B), Color(0xFF312E81), Color(0xFF0369A1)],
          ),
        ),
        child: SafeArea(
          child: _finished ? _buildSummary() : _buildActiveGame(isUrgent),
        ),
      ),
    );
  }

  Widget _buildActiveGame(bool isUrgent) {
    final letters = const ['A', 'B', 'C', 'D'];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          children: [
            // Top HUD bar
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
              child: Row(
                children: [
                  _circleBtn(
                    icon: Icons.close_rounded,
                    tooltip: 'Keluar',
                    onTap: () {
                      SoundService.instance.playTap();
                      Navigator.pop(context);
                    },
                  ),
                  const SizedBox(width: 10),
                  // Countdown timer pill
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isUrgent
                          ? const Color(0xFFEF4444)
                          : Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isUrgent
                            ? const Color(0xFFFDE047)
                            : Colors.white30,
                        width: 1.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.timer_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${_secondsLeft}d',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Score & combo pill
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Skor: $_score',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                            ),
                          ),
                          if (_streak >= 2)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.amber,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '🔥 ${_streak}x',
                                style: const TextStyle(
                                  color: Color(0xFF451A03),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _circleBtn(
                    icon: Icons.draw_rounded,
                    tooltip: 'Coret-Coret',
                    onTap: _openScratchpad,
                  ),
                ],
              ),
            ),

            // Bonus flash strip
            SizedBox(
              height: 26,
              child: _bonusFlash == null
                  ? Text(
                      '⚡ Latihan Kilat • ${widget.appState.activeGrade.name}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    )
                  : Text(
                      _bonusFlash!,
                      style: const TextStyle(
                        color: Color(0xFFFDE047),
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
            ),

            // Main question card
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 16,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _currentTopic.primaryColor
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _currentTopic.title,
                              style: TextStyle(
                                color: _currentTopic.primaryColor,
                                fontWeight: FontWeight.w800,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _currentQuestion.prompt,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.inkDark,
                            ),
                          ),
                          if (_currentQuestion.visual.type !=
                              MathVisualType.none) ...[
                            const SizedBox(height: 12),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 150),
                              child: MathVisualWidget(
                                spec: _currentQuestion.visual,
                                accentColor: _currentTopic.primaryColor,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // 2x2 Options grid
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 2.15,
                      ),
                      itemCount: _currentQuestion.options.length,
                      itemBuilder: (context, idx) {
                        final isSelected = _selectedIndex == idx;
                        final isRight = idx == _currentQuestion.correctIndex;

                        Color bg = Colors.white;
                        Color fg = AppTheme.inkDark;
                        Color border = Colors.white;

                        if (_lockingAnswer) {
                          if (isRight) {
                            bg = AppTheme.emerald;
                            fg = Colors.white;
                            border = const Color(0xFF6EE7B7);
                          } else if (isSelected) {
                            bg = AppTheme.coral;
                            fg = Colors.white;
                            border = const Color(0xFFFCA5A5);
                          }
                        }

                        return Material(
                          color: bg,
                          borderRadius: BorderRadius.circular(18),
                          elevation: 3,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => _onSelectOption(idx),
                            child: Container(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: border, width: 2.2),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 14,
                                    backgroundColor: _lockingAnswer &&
                                            (isRight || isSelected)
                                        ? Colors.white24
                                        : AppTheme.oceanMid
                                            .withValues(alpha: 0.14),
                                    child: Text(
                                      letters[idx % 4],
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 13,
                                        color: _lockingAnswer &&
                                                (isRight || isSelected)
                                            ? Colors.white
                                            : AppTheme.oceanMid,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      _currentQuestion.options[idx],
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w900,
                                        color: fg,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary() {
    final highScore = max(_score, widget.appState.timeAttackHighScore);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 20,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _isNewHighScore ? '🏆' : '⚡',
                  style: const TextStyle(fontSize: 54),
                ),
                const SizedBox(height: 8),
                Text(
                  _isNewHighScore ? 'REKOR BARU!' : 'Waktu Habis!',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.inkDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Hebat, ${widget.appState.settings.childName}!',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppTheme.inkMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _statTile('Skor', '$_score', AppTheme.oceanMid),
                    const SizedBox(width: 10),
                    _statTile('Rekor', '$highScore', AppTheme.amber),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _statTile(
                      'Benar',
                      '$_correctCount/$_totalAnswered',
                      AppTheme.emerald,
                    ),
                    const SizedBox(width: 10),
                    _statTile(
                      'Koin',
                      '+$_coinsAwarded 🪙',
                      const Color(0xFFD97706),
                    ),
                  ],
                ),
                if (_bestStreak >= 3) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.coral.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '🔥 Combo Terbaik: ${_bestStreak}x berturut-turut!',
                      style: const TextStyle(
                        color: AppTheme.coral,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _restartRun,
                    icon: const Icon(Icons.replay_rounded),
                    label: const Text('Main Kilat Lagi!'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.oceanMid,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    SoundService.instance.playTap();
                    Navigator.pop(context);
                  },
                  child: const Text('Kembali ke Peta Pulau'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statTile(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.inkMuted,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circleBtn({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.18),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }
}
