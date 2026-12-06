import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../data/question_generator.dart';
import '../models/curriculum.dart';
import '../models/progress.dart';
import '../models/question.dart';
import '../services/sound_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/bridge_adventure_scene.dart';
import '../widgets/math_scratchpad_sheet.dart';
import '../widgets/math_visual_widget.dart';

class GameplayScreen extends StatefulWidget {
  const GameplayScreen({
    super.key,
    required this.appState,
    required this.topic,
    required this.stageNumber,
  });

  final AppState appState;
  final MathTopic topic;
  final int stageNumber;

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen> {
  late final List<MathQuestion> _questions;
  late final DateTime _startedAt;

  int _currentIndex = 0;
  int _correctCount = 0;
  int _streak = 0;
  int _hintsUsed = 0;
  int? _selectedOption;
  bool _answered = false;
  bool _showHint = false;
  bool _finished = false;
  final List<ScratchStroke> _scratchStrokes = [];

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
    _questions = QuestionGenerator().generateStage(
      topicId: widget.topic.id,
      difficulty: widget.appState.settings.difficulty,
      count: widget.appState.settings.questionsPerStage,
    );
  }

  MathQuestion get _current => _questions[_currentIndex];

  void _selectOption(int index) {
    if (_answered) return;
    final isCorrect = index == _current.correctIndex;
    if (isCorrect) {
      HapticFeedback.lightImpact();
      SoundService.instance.playCorrect();
      _correctCount++;
      _streak++;
    } else {
      HapticFeedback.heavyImpact();
      SoundService.instance.playWrong();
      widget.appState.recordMistake(
        _current,
        topicTitle: widget.topic.title,
      );
      _streak = 0;
    }
    setState(() {
      _selectedOption = index;
      _answered = true;
    });
  }

  Future<void> _nextQuestion() async {
    SoundService.instance.playTap();
    if (_currentIndex + 1 < _questions.length) {
      setState(() {
        _currentIndex++;
        _selectedOption = null;
        _answered = false;
        _showHint = false;
        _scratchStrokes.clear();
      });
    } else {
      await _finishStage();
    }
  }

  int _computeStars() {
    final ratio = _correctCount / _questions.length;
    if (ratio >= 0.9) return 3;
    if (ratio >= 0.65) return 2;
    if (_correctCount > 0) return 1;
    return 0;
  }

  Future<void> _finishStage() async {
    final elapsed = DateTime.now().difference(_startedAt).inSeconds;
    final stars = _computeStars();
    final record = SessionRecord(
      id: '${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      gradeId: widget.topic.gradeId,
      topicId: widget.topic.id,
      stageNumber: widget.stageNumber,
      totalQuestions: _questions.length,
      correctAnswers: _correctCount,
      durationSeconds: elapsed < 1 ? 1 : elapsed,
      starsEarned: stars,
      hintsUsed: _hintsUsed,
    );
    await widget.appState.recordSession(record);
    SoundService.instance.playVictory();
    if (mounted) {
      setState(() => _finished = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) {
      return _buildSummaryScreen();
    }

    final completedSteps =
        _answered && _selectedOption == _current.correctIndex
            ? _currentIndex + 1
            : _currentIndex;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.topic.islandName} • Lv ${widget.stageNumber}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            Text(
              'Soal ${_currentIndex + 1} dari ${_questions.length}',
              style: const TextStyle(fontSize: 12, color: AppTheme.inkMuted),
            ),
          ],
        ),
        actions: [
          if (_streak >= 2)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.coral.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                '🔥 Kombo x$_streak',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.coral,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: TextButton.icon(
              onPressed: () {
                SoundService.instance.playTap();
                MathScratchpadSheet.show(
                  context,
                  questionPrompt: _current.prompt,
                  strokes: _scratchStrokes,
                  accentColor: widget.topic.primaryColor,
                );
              },
              style: TextButton.styleFrom(
                backgroundColor: widget.topic.primaryColor.withValues(alpha: 0.12),
                foregroundColor: widget.topic.primaryColor,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.draw_rounded, size: 17),
              label: const Text(
                'Coretan',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 780;
            final bridgeWidget = BridgeAdventureScene(
              totalSteps: _questions.length,
              completedSteps: completedSteps,
              islandColor: widget.topic.primaryColor,
              celebrating: _answered && _selectedOption == _current.correctIndex,
            );
            final questionCard = _buildQuestionCard();
            final answerArea = _buildAnswerArea(isWide: isWide);

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 980),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      bridgeWidget,
                      const SizedBox(height: 14),
                      if (isWide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 6, child: questionCard),
                            const SizedBox(width: 16),
                            Expanded(flex: 5, child: answerArea),
                          ],
                        )
                      else ...[
                        questionCard,
                        const SizedBox(height: 14),
                        answerArea,
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildQuestionCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: widget.topic.primaryColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    widget.topic.title,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: widget.topic.primaryColor,
                    ),
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _showHint
                    ? null
                    : () {
                        SoundService.instance.playTap();
                        setState(() {
                          _showHint = true;
                          _hintsUsed++;
                        });
                      },
                icon: const Icon(Icons.lightbulb_outline_rounded, size: 18),
                label: const Text('Petunjuk'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: AppTheme.amber,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _current.prompt,
            style: const TextStyle(
              fontSize: 16,
              height: 1.4,
              fontWeight: FontWeight.w700,
              color: AppTheme.inkDark,
            ),
          ),
          if (_showHint) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF9C3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFDE047)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.lightbulb_rounded,
                    color: Color(0xFFCA8A04),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _current.hint,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF854D0E),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_current.visual.type != MathVisualType.none) ...[
            const SizedBox(height: 12),
            MathVisualWidget(
              spec: _current.visual,
              accentColor: widget.topic.primaryColor,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAnswerArea({required bool isWide}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: isWide ? 2.1 : 2.35,
          children: List.generate(_current.options.length, (i) {
            return _buildOptionButton(i);
          }),
        ),
        if (_answered) ...[
          const SizedBox(height: 14),
          _buildFeedbackBanner(),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _nextQuestion,
            style: ElevatedButton.styleFrom(
              backgroundColor: widget.topic.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
            child: Text(
              _currentIndex + 1 < _questions.length
                  ? 'Lanjut Bangun Jembatan →'
                  : 'Buka Peti Harta! 🎁',
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildOptionButton(int index) {
    final isSelected = _selectedOption == index;
    final isCorrect = index == _current.correctIndex;

    Color bg = Colors.white;
    Color border = const Color(0xFFCBD5E1);
    Color fg = AppTheme.inkDark;

    if (_answered) {
      if (isCorrect) {
        bg = const Color(0xFFDCFCE7);
        border = AppTheme.emerald;
        fg = const Color(0xFF065F46);
      } else if (isSelected) {
        bg = const Color(0xFFFEE2E2);
        border = Colors.redAccent;
        fg = const Color(0xFF991B1B);
      }
    }

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _selectOption(index),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: border,
              width: isSelected || (_answered && isCorrect) ? 2.2 : 1.4,
            ),
          ),
          child: Text(
            _current.options[index],
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeedbackBanner() {
    final isRight = _selectedOption == _current.correctIndex;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isRight ? const Color(0xFFECFDF5) : const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isRight ? AppTheme.emerald : AppTheme.coral,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isRight ? Icons.check_circle_rounded : Icons.info_rounded,
            color: isRight ? AppTheme.emerald : AppTheme.coral,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isRight
                      ? 'Keren! Papan jembatan terpasang!'
                      : 'Hampir tepat! Yuk pelajari:',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: isRight
                        ? const Color(0xFF065F46)
                        : const Color(0xFF9A3412),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _current.explanation,
                  style: const TextStyle(fontSize: 13, color: AppTheme.inkDark),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryScreen() {
    final stars = _computeStars();
    final acc = ((_correctCount / _questions.length) * 100).round();

    return Scaffold(
      backgroundColor: AppTheme.oceanDeep,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🎉', style: TextStyle(fontSize: 48)),
                    const SizedBox(height: 8),
                    const Text(
                      'Jembatan Selesai!',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.inkDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${widget.topic.islandName} • Level ${widget.stageNumber}',
                      style: const TextStyle(color: AppTheme.inkMuted),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(3, (i) {
                        final lit = i < stars;
                        return Icon(
                          Icons.star_rounded,
                          size: 48,
                          color: lit ? AppTheme.amber : const Color(0xFFE2E8F0),
                        );
                      }),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        _statBox('Benar', '$_correctCount/${_questions.length}', AppTheme.emerald),
                        const SizedBox(width: 10),
                        _statBox('Akurasi', '$acc%', AppTheme.sapphire),
                        const SizedBox(width: 10),
                        _statBox('Koin', '+${stars * 25 + 10}', AppTheme.amber),
                      ],
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          SoundService.instance.playTap();
                          Navigator.of(context).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: widget.topic.primaryColor,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Kembali ke Peta Pulau'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _statBox(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppTheme.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}
