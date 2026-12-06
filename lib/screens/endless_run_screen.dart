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

class _RunnerObstacle {
  _RunnerObstacle({required this.x});
  double x;
  bool hit = false;
}

class _RunnerGate {
  _RunnerGate({
    required this.x,
    required this.topLabel,
    required this.bottomLabel,
    required this.topIsCorrect,
  });

  double x;
  final String topLabel;
  final String bottomLabel;
  final bool topIsCorrect;
  bool resolved = false;
}

/// Endless Sky Run (#1): 2D Auto-Runner with Double-Jump + 2-Lane Math Gates!
class EndlessRunScreen extends StatefulWidget {
  const EndlessRunScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<EndlessRunScreen> createState() => _EndlessRunScreenState();
}

class _EndlessRunScreenState extends State<EndlessRunScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final FocusNode _focusNode = FocusNode();
  final ValueNotifier<int> _paintTick = ValueNotifier<int>(0);
  final Random _rng = Random();
  final QuestionGenerator _gen = QuestionGenerator();

  Duration _lastTick = Duration.zero;
  double _time = 0;

  ui.Image? _heroSheet;
  ui.Image? _gearSheet;

  // Runner physics
  double _heroY = 0;
  double _heroVy = 0;
  int _jumpsUsed = 0;
  double _speed = 260;
  double _distance = 0;
  int _hearts = 3;
  int _coins = 0;
  int _streak = 0;
  double _invincibleTimer = 0;
  double _spawnTimer = 1.4;
  double _gateTimer = 2.6;
  bool _gameOver = false;
  String? _flashMsg;
  double _flashTimer = 0;

  late MathQuestion _activeQuestion;
  final List<_RunnerObstacle> _obstacles = [];
  final List<_RunnerGate> _gates = [];

  @override
  void initState() {
    super.initState();
    _pickNextQuestion();
    _loadAssets();
    SoundService.instance.startBgm();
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

  void _pickNextQuestion() {
    final topics = widget.appState.activeTopics;
    final topic = topics[_rng.nextInt(topics.length)];
    _activeQuestion = _gen
        .generateStage(
          topicId: topic.id,
          difficulty: widget.appState.settings.difficulty,
          count: 1,
        )
        .first;
  }

  void _jump() {
    if (_gameOver) return;
    if (_jumpsUsed < 2) {
      _heroVy = _jumpsUsed == 0 ? 590 : 520;
      _jumpsUsed++;
      HapticFeedback.selectionClick();
      SoundService.instance.playJump();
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
    final prevDist = _distance.floor();
    final prevHearts = _hearts;
    final prevCoins = _coins;

    _speed = min(430.0, 260.0 + _distance * 0.12);
    _distance += _speed * dt * 0.05;
    if (_invincibleTimer > 0) _invincibleTimer = max(0, _invincibleTimer - dt);
    if (_flashTimer > 0) {
      _flashTimer = max(0, _flashTimer - dt);
      if (_flashTimer == 0) _flashMsg = null;
    }

    // Gravity
    _heroVy -= 1550 * dt;
    _heroY += _heroVy * dt;
    if (_heroY <= 0) {
      _heroY = 0;
      _heroVy = 0;
      _jumpsUsed = 0;
    }

    // Spawn crystal spikes (kept clear of gates)
    _spawnTimer -= dt;
    if (_spawnTimer <= 0) {
      _spawnTimer = 1.6 + _rng.nextDouble() * 1.1;
      final nearGate = _gates.any((g) => (g.x - 860).abs() < 220);
      if (!nearGate) {
        _obstacles.add(_RunnerObstacle(x: 860));
      }
    }

    // Spawn 2-Lane Math Gate
    _gateTimer -= dt;
    if (_gateTimer <= 0 && _gates.isEmpty) {
      _gateTimer = 3.2;
      final rightAns = _activeQuestion.options[_activeQuestion.correctIndex];
      final wrongs = [
        for (int i = 0; i < _activeQuestion.options.length; i++)
          if (i != _activeQuestion.correctIndex) _activeQuestion.options[i],
      ];
      final wrongAns = wrongs[_rng.nextInt(wrongs.length)];
      final topIsRight = _rng.nextBool();
      _gates.add(
        _RunnerGate(
          x: 880,
          topLabel: topIsRight ? rightAns : wrongAns,
          bottomLabel: topIsRight ? wrongAns : rightAns,
          topIsCorrect: topIsRight,
        ),
      );
    }

    // Move & check spikes (hero sits at x = 110)
    const heroX = 110.0;
    for (int i = _obstacles.length - 1; i >= 0; i--) {
      final o = _obstacles[i];
      o.x -= _speed * dt;
      if (!o.hit &&
          _invincibleTimer <= 0 &&
          (o.x - heroX).abs() < 26 &&
          _heroY < 28) {
        o.hit = true;
        _takeDamage('Awas Duri!');
      }
      if (o.x < -60) _obstacles.removeAt(i);
    }

    // Move & check 2-Lane Math Gates
    for (int i = _gates.length - 1; i >= 0; i--) {
      final g = _gates[i];
      g.x -= _speed * dt;
      if (!g.resolved && g.x <= heroX + 18) {
        g.resolved = true;
        final heroInTopLane = _heroY >= 68;
        final passedCorrect = heroInTopLane == g.topIsCorrect;
        if (passedCorrect) {
          _streak++;
          final bonusCoins = _streak >= 3 ? 8 : 5;
          _coins += bonusCoins;
          _distance += 35;
          _flashMsg = _streak >= 3
              ? '🔥 COMBO ${_streak}x! +35m • +$bonusCoins 🪙'
              : '✅ BENAR! +35m • +$bonusCoins 🪙';
          _flashTimer = 1.4;
          SoundService.instance.playCorrect();
          HapticFeedback.lightImpact();
        } else {
          _takeDamage('Salah Gerbang!');
        }
        _pickNextQuestion();
        if (mounted) setState(() {});
      }
      if (g.x < -120) _gates.removeAt(i);
    }

    if (mounted &&
        (prevDist != _distance.floor() ||
            prevHearts != _hearts ||
            prevCoins != _coins)) {
      setState(() {});
    }
  }

  void _takeDamage(String msg) {
    _hearts--;
    _streak = 0;
    _invincibleTimer = 1.25;
    _flashMsg = '💔 $msg';
    _flashTimer = 1.4;
    HapticFeedback.heavyImpact();
    SoundService.instance.playHurt();
    if (_hearts <= 0) {
      _endGame();
    }
  }

  Future<void> _endGame() async {
    _gameOver = true;
    final dist = _distance.floor();
    final totalCoins = max(3, _coins + dist ~/ 40);
    _coins = totalCoins;
    SoundService.instance.stopBgm();
    SoundService.instance.playVictory();
    await widget.appState.recordEndlessRun(
      distance: dist,
      coinsEarned: totalCoins,
    );
    if (mounted) setState(() {});
  }

  void _restart() {
    SoundService.instance.playTap();
    setState(() {
      _heroY = 0;
      _heroVy = 0;
      _jumpsUsed = 0;
      _speed = 260;
      _distance = 0;
      _hearts = 3;
      _coins = 0;
      _streak = 0;
      _invincibleTimer = 0;
      _obstacles.clear();
      _gates.clear();
      _gameOver = false;
      _flashMsg = null;
      _pickNextQuestion();
    });
    SoundService.instance.startBgm();
  }

  @override
  void dispose() {
    SoundService.instance.stopBgm();
    _ticker.dispose();
    _focusNode.dispose();
    _paintTick.dispose();
    _heroSheet?.dispose();
    _gearSheet?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: KeyboardListener(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: (e) {
          if (e is KeyDownEvent &&
              (e.logicalKey == LogicalKeyboardKey.space ||
                  e.logicalKey == LogicalKeyboardKey.arrowUp)) {
            _jump();
          }
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _jump(),
          child: Stack(
            children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _paintTick,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _EndlessRunPainter(
                        heroSheet: _heroSheet,
                        gearSheet: _gearSheet,
                        equippedGearId: widget.appState.equippedGearId,
                        characterIndex: widget.appState.settings.avatarIndex,
                        heroY: _heroY,
                        time: _time,
                        speed: _speed,
                        isHurtFlash: _invincibleTimer > 0 &&
                            (_time * 18).floor().isEven,
                        obstacles: _obstacles,
                        gates: _gates,
                      ),
                    );
                  },
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    // Top HUD
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.black45,
                            child: IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.close_rounded,
                                  color: Colors.white),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _hudPill('🏃 ${_distance.floor()}m', AppTheme.oceanMid),
                          const SizedBox(width: 6),
                          _hudPill('🪙 $_coins', AppTheme.amber),
                          const Spacer(),
                          _hudPill(
                            '❤️' * _hearts + '🖤' * (3 - _hearts),
                            const Color(0xFF0F172A),
                          ),
                        ],
                      ),
                    ),
                    // Active Math Gate Question Banner
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 14),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            _activeQuestion.prompt,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.inkDark,
                            ),
                          ),
                          if (_flashMsg != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              _flashMsg!,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.oceanMid,
                              ),
                            ),
                          ] else
                            const Text(
                              'Tap layar untuk Lompat (bisa 2×) menuju Gerbang Jawaban Benar!',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppTheme.inkMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (_gameOver) _buildGameOverOverlay(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hudPill(String text, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 12.5,
        ),
      ),
    );
  }

  Widget _buildGameOverOverlay() {
    final best = max(_distance.floor(), widget.appState.endlessBestDistance);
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
              const Text('🏃‍♂️', style: TextStyle(fontSize: 52)),
              const SizedBox(height: 6),
              const Text(
                'Sky Run Selesai!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.inkDark,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Jarak: ${_distance.floor()}m • Rekor: ${best}m\nHadiah: +$_coins Koin Bintang 🪙',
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
                  label: const Text('Lari Lagi!'),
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

class _EndlessRunPainter extends CustomPainter {
  _EndlessRunPainter({
    required this.heroSheet,
    required this.gearSheet,
    required this.equippedGearId,
    required this.characterIndex,
    required this.heroY,
    required this.time,
    required this.speed,
    required this.isHurtFlash,
    required this.obstacles,
    required this.gates,
  });

  final ui.Image? heroSheet;
  final ui.Image? gearSheet;
  final String equippedGearId;
  final int characterIndex;
  final double heroY;
  final double time;
  final double speed;
  final bool isHurtFlash;
  final List<_RunnerObstacle> obstacles;
  final List<_RunnerGate> gates;

  @override
  void paint(Canvas canvas, Size size) {
    final groundY = size.height * 0.78;
    // Sky gradient
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size.height),
          const [Color(0xFF0EA5E9), Color(0xFF7DD3FC), Color(0xFFE0F2FE)],
          const [0.0, 0.55, 1.0],
        ),
    );

    // Scrolling fluffy clouds
    final cloudPaint = Paint()..color = Colors.white.withValues(alpha: 0.75);
    for (int i = 0; i < 4; i++) {
      final cx = size.width - ((time * 45 + i * 240) % (size.width + 160)) + 80;
      final cy = size.height * (0.26 + (i % 2) * 0.12);
      canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy), width: 92, height: 34),
          cloudPaint);
    }

    // Scrolling ground strip
    canvas.drawRect(
      Rect.fromLTWH(0, groundY, size.width, size.height - groundY),
      Paint()..color = const Color(0xFF92400E),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, groundY, size.width, 16),
      Paint()..color = const Color(0xFF22C55E),
    );

    // Draw 2-Lane Math Gates (Upper sky lane vs Lower ground lane)
    for (final g in gates) {
      if (g.resolved) continue;
      _drawGateBox(canvas, g.x, groundY - 145, g.topLabel, const Color(0xFF4F46E5));
      _drawGateBox(canvas, g.x, groundY - 42, g.bottomLabel, const Color(0xFF0D9488));
    }

    // Draw Crystal Spikes
    for (final o in obstacles) {
      final path = Path()
        ..moveTo(o.x - 18, groundY + 2)
        ..lineTo(o.x - 6, groundY - 22)
        ..lineTo(o.x + 2, groundY + 2)
        ..lineTo(o.x + 10, groundY - 24)
        ..lineTo(o.x + 20, groundY + 2)
        ..close();
      canvas.drawPath(path, Paint()..color = const Color(0xFFEF4444));
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF450A0A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    // Draw Hero + Equipped Paperdoll Gear
    const heroX = 110.0;
    const drawSize = 84.0;
    const bootPad = 13.0 / 92.0;
    final sy = groundY - heroY - drawSize * (0.5 - bootPad) + 2;
    final jumping = heroY > 4;
    final stateRow = jumping ? 2 : 1;
    final frame = jumping ? 2 : (time * 12).floor() % 8;

    canvas.drawOval(
      Rect.fromCenter(center: Offset(heroX, groundY + 2), width: 38, height: 8),
      Paint()..color = Colors.black26,
    );

    canvas.save();
    canvas.translate(heroX, sy);
    HeroGearRenderer.drawBackGear(
      canvas,
      gearSheet: gearSheet,
      equippedGearId: equippedGearId,
      drawSize: drawSize,
      time: time,
      characterIndex: characterIndex,
      stateRow: stateRow,
      frameIndex: frame,
      isJumping: jumping,
    );
    if (heroSheet != null) {
      final p = Paint()..filterQuality = FilterQuality.none;
      if (isHurtFlash) {
        p.colorFilter =
            const ColorFilter.mode(Color(0xAAEF4444), BlendMode.srcATop);
      }
      canvas.drawImageRect(
        heroSheet!,
        Rect.fromLTWH(frame * 92.0, stateRow * 92.0, 92, 92),
        Rect.fromCenter(center: Offset.zero, width: drawSize, height: drawSize),
        p,
      );
    }
    HeroGearRenderer.drawHeadGear(
      canvas,
      gearSheet: gearSheet,
      equippedGearId: equippedGearId,
      drawSize: drawSize,
      characterIndex: characterIndex,
      stateRow: stateRow,
      frameIndex: frame,
    );
    canvas.restore();
  }

  void _drawGateBox(Canvas canvas, double x, double cy, String text, Color col) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(x, cy), width: 92, height: 52),
      const Radius.circular(14),
    );
    canvas.drawRRect(rect, Paint()..color = col);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = const Color(0xFFFDE047)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 84);
    tp.paint(canvas, Offset(x - tp.width / 2, cy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _EndlessRunPainter oldDelegate) => true;
}
