import 'dart:math';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../data/question_generator.dart';
import '../models/question.dart';
import '../services/sound_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// Split-Screen 2-Player Math Tug-of-War Duel Mode (#9).
class DuelBattleScreen extends StatefulWidget {
  const DuelBattleScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<DuelBattleScreen> createState() => _DuelBattleScreenState();
}

class _DuelBattleScreenState extends State<DuelBattleScreen> {
  static const int _winSteps = 5;

  final Random _rng = Random();
  final QuestionGenerator _gen = QuestionGenerator();

  late MathQuestion _question;
  int _ropePos = 0; // -5 => Player 1 wins, +5 => Player 2 wins
  int _p1Score = 0;
  int _p2Score = 0;
  bool _p1Locked = false;
  bool _p2Locked = false;
  bool _roundResolved = false;
  int? _winner; // 1 or 2

  @override
  void initState() {
    super.initState();
    _loadNextQuestion();
  }

  void _loadNextQuestion() {
    final topics = widget.appState.activeTopics;
    final topic = topics[_rng.nextInt(topics.length)];
    _question = _gen
        .generateStage(
          topicId: topic.id,
          difficulty: widget.appState.settings.difficulty,
          count: 1,
        )
        .first;
    _p1Locked = false;
    _p2Locked = false;
    _roundResolved = false;
  }

  void _onAnswer(int player, int optionIdx) {
    if (_winner != null || _roundResolved) return;
    if (player == 1 && _p1Locked) return;
    if (player == 2 && _p2Locked) return;

    final isCorrect = optionIdx == _question.correctIndex;
    if (isCorrect) {
      HapticFeedback.mediumImpact();
      SoundService.instance.playCorrect();
      setState(() {
        _roundResolved = true;
        if (player == 1) {
          _p1Score++;
          _ropePos--;
        } else {
          _p2Score++;
          _ropePos++;
        }
        if (_ropePos <= -_winSteps) {
          _winner = 1;
          _onMatchWon();
        } else if (_ropePos >= _winSteps) {
          _winner = 2;
          _onMatchWon();
        }
      });
      if (_winner == null) {
        Future.delayed(const Duration(milliseconds: 420), () {
          if (!mounted || _winner != null) return;
          setState(_loadNextQuestion);
        });
      }
    } else {
      HapticFeedback.selectionClick();
      SoundService.instance.playWrong();
      setState(() {
        if (player == 1) {
          _p1Locked = true;
        } else {
          _p2Locked = true;
        }
      });
      Future.delayed(const Duration(milliseconds: 900), () {
        if (!mounted || _roundResolved || _winner != null) return;
        setState(() {
          if (player == 1) _p1Locked = false;
          if (player == 2) _p2Locked = false;
        });
      });
    }
  }

  Future<void> _onMatchWon() async {
    SoundService.instance.playVictory();
    await widget.appState.recordTimeAttack(score: 0, coinsEarned: 20);
  }

  void _rematch() {
    SoundService.instance.playTap();
    setState(() {
      _ropePos = 0;
      _p1Score = 0;
      _p2Score = 0;
      _winner = null;
      _loadNextQuestion();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: _winner != null
            ? _buildWinnerOverlay()
            : LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 760;
                  if (isWide) {
                    return Column(
                      children: [
                        _buildTopRopeBar(),
                        Expanded(
                          child: Row(
                            children: [
                              Expanded(
                                child: _buildPlayerHalf(
                                  player: 1,
                                  color: const Color(0xFF0284C7),
                                  locked: _p1Locked,
                                  score: _p1Score,
                                ),
                              ),
                              Expanded(
                                child: _buildPlayerHalf(
                                  player: 2,
                                  color: const Color(0xFFEA580C),
                                  locked: _p2Locked,
                                  score: _p2Score,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }

                  // Phone Portrait: Player 1 rotated 180° on top, Rope in middle, Player 2 on bottom!
                  return Column(
                    children: [
                      Expanded(
                        child: RotatedBox(
                          quarterTurns: 2,
                          child: _buildPlayerHalf(
                            player: 1,
                            color: const Color(0xFF0284C7),
                            locked: _p1Locked,
                            score: _p1Score,
                          ),
                        ),
                      ),
                      _buildTopRopeBar(),
                      Expanded(
                        child: _buildPlayerHalf(
                          player: 2,
                          color: const Color(0xFFEA580C),
                          locked: _p2Locked,
                          score: _p2Score,
                        ),
                      ),
                    ],
                  );
                },
              ),
      ),
    );
  }

  Widget _buildTopRopeBar() {
    // Normalize -5..+5 -> 0.0..1.0
    final t = ((_ropePos + _winSteps) / (_winSteps * 2)).clamp(0.0, 1.0);
    return Container(
      color: const Color(0xFF0F172A),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              SoundService.instance.playTap();
              Navigator.pop(context);
            },
            icon: const Icon(Icons.close_rounded, color: Colors.white),
            tooltip: 'Keluar',
          ),
          const Text(
            'P1',
            style: TextStyle(
              color: Color(0xFF38BDF8),
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                final knobX = t * (c.maxWidth - 26);
                return SizedBox(
                  height: 26,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      Container(
                        height: 10,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF0284C7), Color(0xFFEA580C)],
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      Center(
                        child: Container(
                          width: 2,
                          height: 18,
                          color: Colors.white54,
                        ),
                      ),
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 220),
                        left: knobX,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFDE047),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFF451A03),
                              width: 2.2,
                            ),
                          ),
                          child: const Center(
                            child: Text('🪢', style: TextStyle(fontSize: 13)),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'P2',
            style: TextStyle(
              color: Color(0xFFFB923C),
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerHalf({
    required int player,
    required Color color,
    required bool locked,
    required int score,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color, color.withValues(alpha: 0.80)],
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'Pemain $player',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  locked ? '⏳ Tunggu...' : 'Tarik: $score',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              _question.prompt,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w900,
                color: AppTheme.inkDark,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.5,
              ),
              itemCount: _question.options.length,
              itemBuilder: (context, idx) {
                return ElevatedButton(
                  onPressed: locked ? null : () => _onAnswer(player, idx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppTheme.inkDark,
                    disabledBackgroundColor: Colors.white54,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                  child: Text(
                    _question.options[idx],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWinnerOverlay() {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(24),
        constraints: const BoxConstraints(maxWidth: 400),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🏆', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 8),
            Text(
              'Pemain $_winner Menang!',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: AppTheme.inkDark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Skor Tarik Tambang: P1 ($_p1Score) vs P2 ($_p2Score)\n+20 Koin Bintang bonus bermain bersama! 🪙',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.inkMuted),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _rematch,
                icon: const Icon(Icons.replay_rounded),
                label: const Text('Tanding Lagi!'),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Kembali ke Peta Pulau'),
            ),
          ],
        ),
      ),
    );
  }
}
