import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/shop_catalog.dart';
import '../services/sound_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/math_scratchpad_sheet.dart';

/// Smart Mistake Review Mode (#7): Practice previously missed questions with
/// step-by-step explanations and coin rewards upon mastery.
class MistakeReviewScreen extends StatefulWidget {
  const MistakeReviewScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<MistakeReviewScreen> createState() => _MistakeReviewScreenState();
}

class _MistakeReviewScreenState extends State<MistakeReviewScreen> {
  final List<ScratchStroke> _scratchStrokes = [];
  int? _selectedIdx;
  bool _answered = false;
  bool _wasCorrect = false;
  int _resolvedCount = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final mistakes = widget.appState.mistakes;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Latih Soal Sulit'),
            actions: [
              if (mistakes.isNotEmpty)
                IconButton(
                  onPressed: () {
                    SoundService.instance.playTap();
                    MathScratchpadSheet.show(
                      context,
                      strokes: _scratchStrokes,
                      questionPrompt: mistakes.first.prompt,
                      accentColor: AppTheme.oceanMid,
                    );
                  },
                  icon: const Icon(Icons.draw_rounded),
                  tooltip: 'Papan Coret-Coret',
                ),
            ],
          ),
          body: mistakes.isEmpty
              ? _buildAllClear()
              : _buildReviewCard(mistakes.first, mistakes.length),
        );
      },
    );
  }

  Widget _buildAllClear() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🎉', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 12),
            const Text(
              'Semua Soal Sulit Sudah Dikuasai!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: AppTheme.inkDark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _resolvedCount > 0
                  ? 'Hebat! Kamu baru saja menaklukkan $_resolvedCount soal sulit (+${_resolvedCount * 8} koin)!'
                  : 'Belum ada soal yang perlu diulang. Terus main dan belajar ya!',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.inkMuted),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Kembali ke Peta Pulau'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewCard(MistakeRecord m, int remaining) {
    final letters = const ['A', 'B', 'C', 'D'];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppTheme.coral.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '🎯 Sisa $remaining Soal Sulit',
                    style: const TextStyle(
                      color: AppTheme.coral,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  m.topicTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    color: AppTheme.oceanMid,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m.prompt,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.inkDark,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...List.generate(m.options.length, (i) {
                    final isSelected = _selectedIdx == i;
                    final isRight = i == m.correctIndex;
                    Color bg = const Color(0xFFF8FAFC);
                    Color border = const Color(0xFFE2E8F0);
                    Color fg = AppTheme.inkDark;

                    if (_answered) {
                      if (isRight) {
                        bg = AppTheme.emerald;
                        border = AppTheme.emerald;
                        fg = Colors.white;
                      } else if (isSelected) {
                        bg = AppTheme.coral;
                        border = AppTheme.coral;
                        fg = Colors.white;
                      }
                    }

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Material(
                        color: bg,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: _answered ? null : () => _selectOption(m, i),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: border, width: 1.8),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 13,
                                  backgroundColor: _answered &&
                                          (isRight || isSelected)
                                      ? Colors.white24
                                      : AppTheme.oceanMid
                                          .withValues(alpha: 0.14),
                                  child: Text(
                                    letters[i % 4],
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      color: _answered &&
                                              (isRight || isSelected)
                                          ? Colors.white
                                          : AppTheme.oceanMid,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    m.options[i],
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: fg,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),

            // Step-by-step explanation card
            if (_answered) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _wasCorrect
                      ? AppTheme.emerald.withValues(alpha: 0.10)
                      : AppTheme.amber.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: _wasCorrect ? AppTheme.emerald : AppTheme.amber,
                    width: 1.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _wasCorrect
                          ? '✅ Benar! Soal ditaklukkan (+8 Koin 🪙)'
                          : '💡 Pembahasan Langkah demi Langkah',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        color: _wasCorrect
                            ? AppTheme.emerald
                            : const Color(0xFFB45309),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Petunjuk: ${m.hint}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.inkDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      m.explanation.isNotEmpty
                          ? m.explanation
                          : 'Jawaban yang tepat adalah ${m.correctAnswer}.',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.inkDark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          SoundService.instance.playTap();
                          if (_wasCorrect) {
                            await widget.appState
                                .resolveMistake(m.prompt, coinsReward: 8);
                            _resolvedCount++;
                          }
                          setState(() {
                            _selectedIdx = null;
                            _answered = false;
                            _wasCorrect = false;
                            _scratchStrokes.clear();
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _wasCorrect
                              ? AppTheme.emerald
                              : AppTheme.oceanMid,
                          foregroundColor: Colors.white,
                        ),
                        child: Text(
                          _wasCorrect ? 'Lanjut Soal Berikutnya →' : 'Coba Lagi',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _selectOption(MistakeRecord m, int idx) {
    final correct = idx == m.correctIndex;
    if (correct) {
      HapticFeedback.lightImpact();
      SoundService.instance.playCorrect();
    } else {
      HapticFeedback.heavyImpact();
      SoundService.instance.playWrong();
    }
    setState(() {
      _selectedIdx = idx;
      _answered = true;
      _wasCorrect = correct;
    });
  }
}
