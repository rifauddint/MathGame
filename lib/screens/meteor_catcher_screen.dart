import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../data/question_generator.dart';
import '../models/math_character.dart';
import '../models/question.dart';
import '../services/sound_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/hero_gear_helper.dart';

class _FallingMeteor {
  _FallingMeteor({
    required this.xFrac,
    required this.yFrac,
    required this.speed,
    required this.label,
    required this.isCorrect,
  });

  double xFrac; // 0.12 .. 0.88
  double yFrac; // 0.0 .. 1.0
  final double speed;
  final String label;
  final bool isCorrect;
}

/// Math Star Catcher (#2): Slide your hero left & right to catch falling
/// answer meteors matching the question at the top of the starry sky!
class MeteorCatcherScreen extends StatefulWidget {
  const MeteorCatcherScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<MeteorCatcherScreen> createState() => _MeteorCatcherScreenState();
}

class _MeteorCatcherScreenState extends State<MeteorCatcherScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<int> _paintTick = ValueNotifier<int>(0);
  final Random _rng = Random();
  final QuestionGenerator _gen = QuestionGenerator();

  Duration _lastTick = Duration.zero;
  double _time = 0;
  ui.Image? _heroSheet;
  ui.Image? _gearSheet;

  double _heroXFrac = 0.5;
  bool _facingRight = true;
  int _score = 0;
  int _coins = 0;
  int _streak = 0;
  int _hearts = 3;
  bool _gameOver = false;
  String? _feedback;
  double _feedbackTimer = 0;

  late MathQuestion _question;
  final List<_FallingMeteor> _meteors = [];

  @override
  void initState() {
    super.initState();
    _spawnWave();
    _loadAssets();
    _ticker = createTicker(_onTick)..start();
  }

  Future<void> _loadAssets() async {
    Future<ui.Image?> loadImg(String path) async {
      try {
        final d = await rootBundle.load(path);
        final c = await ui.instantiateImageCodec(d.buffer.asUint8List());
        return (await c.getNextFrame()).image;
      } catch (_) {
        return null;
      }
    }

    final char = MathCharacter.byIndex(widget.appState.settings.avatarIndex);
    final imgs = await Future.wait([
      loadImg(char.spriteSheetAsset),
      loadImg('assets/sprites/hero_gear_spritesheet.png'),
    ]);
    if (!mounted) {
      for (final i in imgs) {
        i?.dispose();
      }
      return;
    }
    setState(() {
      _heroSheet = imgs[0];
      _gearSheet = imgs[1];
    });
  }

  void _spawnWave() {
    final topics = widget.appState.activeTopics;
    final topic = topics[_rng.nextInt(topics.length)];
    _question = _gen
        .generateStage(
          topicId: topic.id,
          difficulty: widget.appState.settings.difficulty,
          count: 1,
        )
        .first;
    _meteors.clear();
    final slots = [0.16, 0.39, 0.62, 0.84]..shuffle(_rng);
    final baseSpeed = min(0.32, 0.15 + (_score / 400.0) * 0.08);
    for (int i = 0; i < _question.options.length; i++) {
      _meteors.add(
        _FallingMeteor(
          xFrac: slots[i % slots.length],
          yFrac: 0.06 - i * 0.11,
          speed: baseSpeed + _rng.nextDouble() * 0.03,
          label: _question.options[i],
          isCorrect: i == _question.correctIndex,
        ),
      );
    }
  }

  void _onTick(Duration elapsed) {
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }
    final dt = ((elapsed - _lastTick).inMicroseconds / 1e6).clamp(0.0, 0.04);
    _lastTick = elapsed;
    _time += dt;

    if (!_gameOver) {
      _update(dt);
      _paintTick.value++;
    }
  }

  void _update(double dt) {
    if (_feedbackTimer > 0) {
      _feedbackTimer = max(0, _feedbackTimer - dt);
      if (_feedbackTimer == 0 && mounted) {
        setState(() => _feedback = null);
      }
    }

    bool waveDone = false;
    bool missedCorrect = false;
    for (int i = _meteors.length - 1; i >= 0; i--) {
      final m = _meteors[i];
      m.yFrac += m.speed * dt;

      // Catch zone near hero (yFrac ~ 0.78..0.88)
      if (m.yFrac >= 0.74 &&
          m.yFrac <= 0.88 &&
          (m.xFrac - _heroXFrac).abs() < 0.11) {
        if (m.isCorrect) {
          _streak++;
          final pts = 10 * (_streak >= 3 ? 2 : 1);
          _score += pts;
          _coins += 3;
          _feedback = '⭐ TANGKAP! +$pts Poin (+3 🪙)';
          _feedbackTimer = 1.3;
          HapticFeedback.lightImpact();
          SoundService.instance.playCorrect();
          waveDone = true;
          break;
        } else {
          _meteors.removeAt(i);
          _loseHeart('Meteor Jebakan!');
          return;
        }
      }

      if (m.yFrac > 0.96) {
        if (m.isCorrect) missedCorrect = true;
        _meteors.removeAt(i);
      }
    }

    if (missedCorrect) {
      _loseHeart('Meteor Benar Terlewat!');
      if (!_gameOver) {
        _spawnWave();
        if (mounted) setState(() {});
      }
    } else if (waveDone || _meteors.isEmpty) {
      _spawnWave();
      if (mounted) setState(() {});
    }
  }

  void _loseHeart(String msg) {
    _hearts--;
    _streak = 0;
    _feedback = '💔 $msg';
    _feedbackTimer = 1.4;
    HapticFeedback.heavyImpact();
    SoundService.instance.playHurt();
    if (_hearts <= 0) {
      _finish();
    } else if (mounted) {
      setState(() {});
    }
  }

  Future<void> _finish() async {
    _gameOver = true;
    final bonusCoins = max(_coins, _score ~/ 8);
    _coins = bonusCoins;
    SoundService.instance.playVictory();
    await widget.appState.recordMeteorCatcher(
      score: _score,
      coinsEarned: bonusCoins,
    );
    if (mounted) setState(() {});
  }

  void _restart() {
    SoundService.instance.playTap();
    setState(() {
      _score = 0;
      _coins = 0;
      _streak = 0;
      _hearts = 3;
      _heroXFrac = 0.5;
      _gameOver = false;
      _feedback = null;
      _spawnWave();
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    _paintTick.dispose();
    _heroSheet?.dispose();
    _gearSheet?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragUpdate: (d) {
              if (_gameOver) return;
              final next =
                  (_heroXFrac + d.delta.dx / constraints.maxWidth).clamp(0.1, 0.9);
              _facingRight = d.delta.dx >= 0;
              _heroXFrac = next;
            },
            onTapDown: (d) {
              if (_gameOver) return;
              final target =
                  (d.localPosition.dx / constraints.maxWidth).clamp(0.1, 0.9);
              _facingRight = target >= _heroXFrac;
              _heroXFrac = target;
            },
            child: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _paintTick,
                    builder: (context, _) {
                      return CustomPaint(
                        painter: _MeteorCatcherPainter(
                          heroSheet: _heroSheet,
                          gearSheet: _gearSheet,
                          equippedGearId: widget.appState.equippedGearId,
                          characterIndex: widget.appState.settings.avatarIndex,
                          heroXFrac: _heroXFrac,
                          facingRight: _facingRight,
                          time: _time,
                          meteors: _meteors,
                        ),
                      );
                    },
                  ),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Colors.white12,
                              child: IconButton(
                                onPressed: () => Navigator.pop(context),
                                icon: const Icon(Icons.close_rounded,
                                    color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _pill('☄️ Skor: $_score', const Color(0xFF4F46E5)),
                            const SizedBox(width: 6),
                            _pill('🪙 $_coins', AppTheme.amber),
                            const Spacer(),
                            _pill(
                              '❤️' * _hearts + '🖤' * (3 - _hearts),
                              Colors.black54,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 14),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          children: [
                            Text(
                              _question.prompt,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.inkDark,
                              ),
                            ),
                            Text(
                              _feedback ??
                                  'Geser karakter kiri/kanan untuk menangkap Meteor Jawaban Benar!',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: _feedback != null
                                    ? AppTheme.oceanMid
                                    : AppTheme.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (_gameOver) _buildSummary(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _pill(String text, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildSummary() {
    final best = max(_score, widget.appState.meteorBestScore);
    return Container(
      color: Colors.black54,
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          constraints: const BoxConstraints(maxWidth: 380),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('☄️', style: TextStyle(fontSize: 54)),
              const SizedBox(height: 6),
              const Text(
                'Penangkap Meteor Hebat!',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.inkDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Skor: $_score • Rekor: $best\nHadiah: +$_coins Koin Bintang 🪙',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.inkMuted,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _restart,
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text('Main Lagi!'),
                ),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Kembali ke Peta Pulau'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MeteorCatcherPainter extends CustomPainter {
  _MeteorCatcherPainter({
    required this.heroSheet,
    required this.gearSheet,
    required this.equippedGearId,
    required this.characterIndex,
    required this.heroXFrac,
    required this.facingRight,
    required this.time,
    required this.meteors,
  });

  final ui.Image? heroSheet;
  final ui.Image? gearSheet;
  final String equippedGearId;
  final int characterIndex;
  final double heroXFrac;
  final bool facingRight;
  final double time;
  final List<_FallingMeteor> meteors;

  @override
  void paint(Canvas canvas, Size size) {
    final groundY = size.height * 0.86;
    // Starry night sky gradient
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size.height),
          const [Color(0xFF0F172A), Color(0xFF1E1B4B), Color(0xFF312E81)],
          const [0.0, 0.55, 1.0],
        ),
    );

    // Twinkling stars
    final starPaint = Paint();
    for (int i = 0; i < 24; i++) {
      final sx = ((i * 73.0) % 100.0) / 100.0 * size.width;
      final sy = ((i * 41.0) % 72.0) / 100.0 * size.height;
      final a = 0.35 + 0.55 * sin(time * 3.0 + i).abs();
      starPaint.color = Colors.white.withValues(alpha: a);
      canvas.drawCircle(Offset(sx, sy), i.isEven ? 2.0 : 1.3, starPaint);
    }

    // Island grass platform at bottom
    canvas.drawRect(
      Rect.fromLTWH(0, groundY, size.width, size.height - groundY),
      Paint()..color = const Color(0xFF065F46),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, groundY, size.width, 12),
      Paint()..color = const Color(0xFF34D399),
    );

    // Falling Glowing Answer Meteors
    for (final m in meteors) {
      if (m.yFrac < -0.05) continue;
      final mx = m.xFrac * size.width;
      final my = m.yFrac * size.height;

      // Fiery meteor tail upward
      canvas.drawLine(
        Offset(mx, my - 22),
        Offset(mx, my - 52),
        Paint()
          ..color = const Color(0xFFF59E0B).withValues(alpha: 0.55)
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        Offset(mx, my),
        30,
        Paint()..color = const Color(0xFF4F46E5),
      );
      canvas.drawCircle(
        Offset(mx, my),
        30,
        Paint()
          ..color = const Color(0xFFFDE047)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: m.label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 54);
      tp.paint(canvas, Offset(mx - tp.width / 2, my - tp.height / 2));
    }

    // Hero explorer + Equipped Paperdoll Gear
    final hx = heroXFrac * size.width;
    const drawSize = 86.0;
    const bootPad = 13.0 / 92.0;
    final hy = groundY - drawSize * (0.5 - bootPad) + 2;
    final dir = facingRight ? 1.0 : -1.0;
    final frame = (time * 9).floor() % 8;

    canvas.drawOval(
      Rect.fromCenter(center: Offset(hx, groundY + 2), width: 42, height: 9),
      Paint()..color = Colors.black38,
    );

    canvas.save();
    canvas.translate(hx, hy);
    canvas.scale(dir, 1.0);
    HeroGearRenderer.drawBackGear(
      canvas,
      gearSheet: gearSheet,
      equippedGearId: equippedGearId,
      drawSize: drawSize,
      time: time,
      characterIndex: characterIndex,
      stateRow: 1,
      frameIndex: frame,
    );
    if (heroSheet != null) {
      canvas.drawImageRect(
        heroSheet!,
        Rect.fromLTWH(frame * 92.0, 92.0, 92, 92),
        Rect.fromCenter(center: Offset.zero, width: drawSize, height: drawSize),
        Paint()..filterQuality = FilterQuality.none,
      );
    }
    HeroGearRenderer.drawHeadGear(
      canvas,
      gearSheet: gearSheet,
      equippedGearId: equippedGearId,
      drawSize: drawSize,
      characterIndex: characterIndex,
      stateRow: 1,
      frameIndex: frame,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MeteorCatcherPainter oldDelegate) => true;
}
