import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../data/question_generator.dart';
import '../game/wonder_level_builder.dart';
import '../models/curriculum.dart';
import '../models/math_character.dart';
import '../models/progress.dart';
import '../models/question.dart';
import '../services/sound_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/character_profile_dialog.dart';
import '../widgets/math_scratchpad_sheet.dart';
import '../widgets/math_visual_widget.dart';
import '../widgets/wonder_world_painter.dart';

class WonderAdventureScreen extends StatefulWidget {
  const WonderAdventureScreen({
    super.key,
    required this.appState,
    required this.topic,
    required this.stageNumber,
  });

  final AppState appState;
  final MathTopic topic;
  final int stageNumber;

  @override
  State<WonderAdventureScreen> createState() => _WonderAdventureScreenState();
}

class _WonderAdventureScreenState extends State<WonderAdventureScreen>
    with SingleTickerProviderStateMixin {
  static const double _zoneWidth = WonderPhysicsConfig.zoneWidth;
  static const double _moveSpeed = WonderPhysicsConfig.moveSpeed;
  static const double _riseGravity = WonderPhysicsConfig.riseGravity;
  static const double _fallGravity = WonderPhysicsConfig.fallGravity;
  static const double _terminalFallSpeed = WonderPhysicsConfig.terminalFallSpeed;
  static const double _jumpVelocity = WonderPhysicsConfig.jumpVelocity;
  static const double _wonderJumpVelocity = WonderPhysicsConfig.wonderJumpVelocity;
  static const double _coyoteWindow = WonderPhysicsConfig.coyoteWindow;
  static const double _jumpBufferWindow = WonderPhysicsConfig.jumpBufferWindow;

  late final List<MathQuestion> _questions;
  late final DateTime _startedAt;
  late final Ticker _ticker;
  final FocusNode _focusNode = FocusNode();
  final Random _rng = Random();

  ui.Image? _spriteSheet;
  ui.Image? _characterSheet;
  ui.Image? _explorerStateSheet;
  ui.Image? _groundTileset;
  ui.Image? _skyPlatformTileset;
  ui.Image? _propsSheet;
  ui.Image? _skyBg;
  ui.Image? _gateArchImg;
  ui.Image? _grassTreeImg;
  ui.Image? _cloudPlatformImg;
  ui.Image? _enemiesSheet;
  ui.Image? _heroGearSheet;
  ui.Image? _petsSheet;
  bool _assetsReady = false;
  double _trailSpawnTimer = 0;
  final List<Offset> _heroTrailHistory = [];
  double _petX = 48;
  double _petY = 0;
  bool _shieldReady = false;
  WonderEffectType _wonderEffectType = WonderEffectType.moonGravity;
  double _coinRainTimer = 0;
  final ValueNotifier<int> _paintTick = ValueNotifier<int>(0);
  final Set<LogicalKeyboardKey> _heldKeys = {};
  final Map<int, double> _gateOpenProgress = {};
  bool _showVisualCloud = true;
  final List<ScratchStroke> _scratchStrokes = [];
  bool _wasInArena = false;
  int _lastWonderSecond = 0;
  Duration _lastTick = Duration.zero;
  double _time = 0;

  // Proper game animation state machine (idle, walk, jump, hurt)
  HeroAnimState _heroAnimState = HeroAnimState.idle;
  double _stateAnimTime = 0;
  int _animFrame = 0;
  double _hurtTimer = 0;
  double _invincibleTimer = 0;

  // Hero physics state (heroY = height above ground, >= 0)
  double _heroX = 90;
  double _heroY = 0;
  double _heroVx = 0;
  double _heroVy = 0;
  bool _facingRight = true;
  double _heroSquashX = 1.0;
  double _heroSquashY = 1.0;
  double _cameraX = 0;

  // Input flags & platformer feel timers (from platformer skill)
  double _joystickAxis = 0.0; // -1.0 (left) .. 0.0 .. +1.0 (right)
  bool _jumpHeld = false;
  bool _isGrounded = true;
  double _coyoteTimer = 0;
  double _jumpBufferTimer = 0;
  double _shakeTimer = 0;
  double _shakeIntensity = 0;
  double _bannerTimer = 0;
  WonderPlatform? _standingPlatform;

  // World objects
  late WonderBiomeTheme _biome;
  final List<WonderAnswerBlock> _blocks = [];
  final List<WonderPlatform> _platforms = [];
  final List<WonderBouncePad> _bouncePads = [];
  final List<WonderBoostRing> _boostRings = [];
  final List<WonderWaterGap> _waterGaps = [];
  final List<WonderSpike> _spikes = [];
  final List<WonderSceneryProp> _sceneryProps = [];
  final List<WonderCoin> _coins = [];
  final List<WonderCrystalCoin> _crystalCoins = [];
  int _crystalsCollected = 0;
  final List<WonderSlime> _slimes = [];
  final List<WonderFlowerItem> _flowers = [];
  final List<WonderParticle> _particles = [];
  final List<FloatingPopup> _popups = [];
  final List<double> _gatePositions = [];
  final List<double> _arenaStartXs = [];
  final Set<int> _openedGates = {};
  final Set<int> _zoneHadMistake = {};
  double _goalX = 0;

  // Game progress
  int _activeZone = 0;
  int _firstTryCorrect = 0;
  int _streak = 0;
  int _coinsEarned = 0;
  int _hintsUsed = 0;
  bool _showHint = false;
  bool _wonderMode = false;
  double _wonderTimer = 0;
  bool _paused = false;
  bool _goalReached = false;
  bool _finished = false;
  String? _statusBanner;
  Color _statusBannerColor = AppTheme.emerald;

  bool get _isBossStage => widget.stageNumber >= 5;

  // Interactive Stage 5 Boss Battle state machine
  static const int _bossMaxHp = 3;
  BossArchetype _bossArchetype = BossArchetype.crystalGuardian;
  int _bossHp = _bossMaxHp;
  bool _bossActive = false;
  double _bossX = 0;
  double _bossY = 60;
  double _bossVx = -115;
  double _bossVy = 0;
  bool _bossFacingLeft = true;
  BossPhase _bossPhase = BossPhase.waiting;
  double _bossStateTimer = 1.6;
  double _bossHitFlashTimer = 0;
  int _bossAttackCount = 0;
  final List<WonderBossProjectile> _bossProjectiles = [];
  final List<WonderBossStar> _bossStars = [];

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
    _questions = QuestionGenerator().generateStage(
      topicId: widget.topic.id,
      difficulty: widget.appState.settings.difficulty,
      count: widget.appState.settings.questionsPerStage,
    );
    _buildWorld();
    _loadSpriteSheet();
    SoundService.instance.startBgm();
    _ticker = createTicker(_onTick)..start();
  }

  void _buildWorld() {
    final level = WonderLevelBuilder.build(
      _questions,
      stageNumber: widget.stageNumber,
      topicId: widget.topic.id,
      runSeed: _rng.nextInt(1000000),
    );
    _biome = level.biome;
    _blocks.addAll(level.blocks);
    _platforms.addAll(level.platforms);
    _bouncePads.addAll(level.bouncePads);
    _boostRings.addAll(level.boostRings);
    _waterGaps.addAll(level.waterGaps);
    _spikes.addAll(level.spikes);
    _sceneryProps.addAll(level.sceneryProps);
    _coins.addAll(level.coins);
    _crystalCoins.addAll(level.crystalCoins);
    _bossArchetype = level.bossArchetype;
    _slimes.addAll(level.slimes);
    _flowers.addAll(level.flowers);
    _gatePositions.addAll(level.gatePositions);
    _arenaStartXs.addAll(level.arenaStartXs);
    _goalX = level.goalX;
    _petX = _heroX - 44;
    _petY = 0;
    _shieldReady = widget.appState.equippedBadgeId == 'badge_shield';

    if (_isBossStage) {
      _bossHp = _bossMaxHp;
      _bossActive = false;
      _bossX = _goalX - 180;
      _bossY = 64;
      _bossPhase = BossPhase.waiting;
      _bossStateTimer = 1.6;
    }

    // Show welcoming level theme & difficulty intro banner!
    _statusBanner = '${level.levelTitle} — ${level.levelSubtitle}';
    _statusBannerColor = widget.topic.primaryColor;
    _bannerTimer = 3.2;
  }

  Future<void> _loadSpriteSheet() async {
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
    final loaded = await Future.wait([
      loadImg('assets/sprites/wonder_spritesheet.png'),
      loadImg(char.spriteSheetAsset),
      loadImg('assets/sprites/island_ground_tileset.png'),
      loadImg('assets/sprites/sky_platform_tileset.png'),
      loadImg('assets/sprites/props_spritesheet.png'),
      loadImg('assets/sprites/wonder_sky_bg.png'),
      loadImg('assets/sprites/gate_arch.png'),
      loadImg('assets/sprites/grass_tree.png'),
      loadImg('assets/sprites/cloud_platform.png'),
      loadImg('assets/sprites/enemies_spritesheet.png'),
      loadImg('assets/sprites/hero_gear_spritesheet.png'),
      loadImg('assets/sprites/pets_spritesheet.png'),
    ]);

    if (!mounted) {
      for (final img in loaded) {
        img?.dispose();
      }
      return;
    }

    setState(() {
      _spriteSheet = loaded[0];
      _explorerStateSheet = loaded[1];
      _groundTileset = loaded[2];
      _skyPlatformTileset = loaded[3];
      _propsSheet = loaded[4];
      _skyBg = loaded[5];
      _gateArchImg = loaded[6];
      _grassTreeImg = loaded[7];
      _cloudPlatformImg = loaded[8];
      _enemiesSheet = loaded[9];
      _heroGearSheet = loaded[10];
      _petsSheet = loaded[11];
      _assetsReady = true;
    });
  }

  @override
  void dispose() {
    SoundService.instance.stopBgm();
    _ticker.dispose();
    _focusNode.dispose();
    _paintTick.dispose();
    _spriteSheet?.dispose();
    _characterSheet?.dispose();
    _explorerStateSheet?.dispose();
    _groundTileset?.dispose();
    _skyPlatformTileset?.dispose();
    _propsSheet?.dispose();
    _skyBg?.dispose();
    _gateArchImg?.dispose();
    _grassTreeImg?.dispose();
    _cloudPlatformImg?.dispose();
    _enemiesSheet?.dispose();
    _heroGearSheet?.dispose();
    _petsSheet?.dispose();
    super.dispose();
  }

  void _triggerJump() {
    if (_finished || _goalReached) return;
    _jumpHeld = true;
    _jumpBufferTimer = _jumpBufferWindow;
  }

  void _releaseJump() {
    _jumpHeld = false;
    // Variable jump height (cut upward momentum early for crisp short hops)
    if (_heroVy > 220) {
      _heroVy *= 0.56;
    }
  }

  bool get _hasDashBadge => widget.appState.equippedBadgeId == 'badge_dash';
  bool get _hasParachuteBadge =>
      widget.appState.equippedBadgeId == 'badge_parachute';
  bool get _hasMagnetBadge => widget.appState.equippedBadgeId == 'badge_magnet';
  bool get _isMegaHero =>
      _wonderMode && _wonderEffectType == WonderEffectType.megaHero;

  void _executeJump() {
    final baseJump =
        (_wonderMode && _wonderEffectType == WonderEffectType.moonGravity)
            ? _wonderJumpVelocity
            : _jumpVelocity;
    _heroVy = _hasDashBadge ? baseJump * 1.07 : baseJump;
    _isGrounded = false;
    _standingPlatform = null;
    _coyoteTimer = 0;
    _jumpBufferTimer = 0;
    _heroSquashX = 0.78;
    _heroSquashY = 1.26;
    HapticFeedback.selectionClick();
    SoundService.instance.playJump();
  }

  void _triggerShake({double duration = 0.12, double intensity = 5.0}) {
    _shakeTimer = duration;
    _shakeIntensity = intensity;
  }

  void _spawnBurst(double x, double y, List<Color> colors, {int count = 12}) {
    for (int i = 0; i < count; i++) {
      final angle = _rng.nextDouble() * pi * 2;
      final speed = 70 + _rng.nextDouble() * 190;
      _particles.add(
        WonderParticle(
          x: x,
          y: y,
          vx: cos(angle) * speed,
          vy: sin(angle) * speed + 90,
          color: colors[i % colors.length],
          size: 4 + _rng.nextDouble() * 4.5,
          life: 0.55 + _rng.nextDouble() * 0.25,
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

    if (_assetsReady && !_finished && !_paused) {
      final prevZone = _activeZone;
      final prevCoins = _coinsEarned;
      final prevWonder = _wonderMode;
      final prevBanner = _statusBanner;
      final prevHint = _showHint;
      final prevBossHp = _bossHp;
      final prevBossActive = _bossActive;

      _updatePhysics(dt);

      // Animate unlocked crystal obelisk gates smoothly sinking into the earth!
      for (final gateIdx in _openedGates) {
        final cur = _gateOpenProgress[gateIdx] ?? 0.0;
        if (cur < 1.0) {
          final next = (cur + dt / 0.68).clamp(0.0, 1.0);
          _gateOpenProgress[gateIdx] = next;
          if (cur < 0.85 && _rng.nextDouble() < 0.35) {
            _spawnBurst(_gatePositions[gateIdx], 10, const [
              Color(0xFF4ADE80),
              Color(0xFFFDE047),
              Color(0xFFD97706),
            ], count: 2);
          }
        }
      }

      // Repaint ONLY the game canvas at 60 FPS (zero full-Scaffold rebuild jitter!)
      _paintTick.value++;

      // Rebuild HUD only when HUD-visible state actually changed
      final nowInArena = _activeZone < _arenaStartXs.length &&
          _heroX >= _arenaStartXs[_activeZone] - 20;
      final wonderSec = _wonderMode ? _wonderTimer.ceil() : 0;
      if (mounted &&
          (prevZone != _activeZone ||
              prevCoins != _coinsEarned ||
              prevWonder != _wonderMode ||
              prevBanner != _statusBanner ||
              prevHint != _showHint ||
              prevBossHp != _bossHp ||
              prevBossActive != _bossActive ||
              nowInArena != _wasInArena ||
              wonderSec != _lastWonderSecond)) {
        _wasInArena = nowInArena;
        _lastWonderSecond = wonderSec;
        setState(() {});
      }
    }
  }

  void _updatePhysics(double dt) {
    // 0. Update moving 2.5D platforms, crumbling clouds, bounce pads & boost rings
    for (final p in _platforms) {
      p.prevX = p.worldX;
      p.prevY = p.worldY;
      if (p.moveType == PlatformMoveType.horizontal) {
        p.worldX = p.baseX + sin(_time * p.moveSpeed + p.phase) * p.moveRange;
      } else if (p.moveType == PlatformMoveType.vertical) {
        p.worldY = p.baseY + sin(_time * p.moveSpeed + p.phase) * p.moveRange;
      } else if (p.moveType == PlatformMoveType.crumblingCloud) {
        if (p.respawnTimer > 0) {
          p.respawnTimer = max(0, p.respawnTimer - dt);
        } else if (p.crumbling) {
          p.crumbleTimer -= dt;
          if (p.crumbleTimer <= 0) {
            p.crumbling = false;
            p.respawnTimer = 2.2;
            if (_standingPlatform == p) {
              _standingPlatform = null;
              _isGrounded = false;
            }
            _spawnBurst(p.worldX, p.worldY, const [
              Colors.white,
              Color(0xFFE0F2FE),
              Color(0xFFFEF08A),
            ], count: 10);
          }
        }
      }
    }
    for (final pad in _bouncePads) {
      if (pad.compressTimer > 0) {
        pad.compressTimer = max(0, pad.compressTimer - dt);
      }
    }
    for (final ring in _boostRings) {
      if (ring.cooldown > 0) {
        ring.cooldown = max(0, ring.cooldown - dt);
      }
    }
    if (_shakeTimer > 0) {
      _shakeTimer = max(0, _shakeTimer - dt);
    }
    if (_bannerTimer > 0) {
      _bannerTimer = max(0, _bannerTimer - dt);
      if (_bannerTimer == 0 && _statusBanner != null) {
        _statusBanner = null;
      }
    }

    // Carry hero along with moving platform if currently standing on one
    if (_standingPlatform != null && _isGrounded) {
      _heroX += _standingPlatform!.deltaX;
      _heroY = _standingPlatform!.worldY;
    }

    // 1. Smooth frame-rate-independent horizontal movement (joystick + keyboard!)
    final keyLeft = _heldKeys.contains(LogicalKeyboardKey.arrowLeft) ||
        _heldKeys.contains(LogicalKeyboardKey.keyA);
    final keyRight = _heldKeys.contains(LogicalKeyboardKey.arrowRight) ||
        _heldKeys.contains(LogicalKeyboardKey.keyD);

    double inputAxis = _joystickAxis;
    if (keyLeft && !keyRight) {
      inputAxis = -1.0;
    } else if (keyRight && !keyLeft) {
      inputAxis = 1.0;
    }

    double targetVx = 0;
    final effectiveSpeed = _hasDashBadge ? _moveSpeed * 1.15 : _moveSpeed;
    if (!_goalReached && inputAxis.abs() > 0.08) {
      targetVx = inputAxis.clamp(-1.0, 1.0) * effectiveSpeed;
      _facingRight = inputAxis > 0;
    }
    final vxBlend = 1.0 - exp(-18.0 * dt);
    _heroVx = ui.lerpDouble(_heroVx, targetVx, vxBlend)!;
    if (_heroVx.abs() < 2.0 && targetVx == 0) _heroVx = 0;
    double nextX = _heroX + _heroVx * dt;

    // World left boundary & locked gate collision
    if (nextX < 36) nextX = 36;
    for (int i = 0; i < _gatePositions.length; i++) {
      if (!_openedGates.contains(i)) {
        final limit = _gatePositions[i] - 32;
        if (_heroX <= limit + 8 && nextX > limit) {
          nextX = limit;
        }
      }
    }
    if (nextX > _goalX + 40) nextX = _goalX + 40;
    _heroX = nextX;

    // Update coyote & jump buffer windows
    if (_isGrounded) {
      _coyoteTimer = _coyoteWindow;
    } else if (_coyoteTimer > 0) {
      _coyoteTimer = max(0, _coyoteTimer - dt);
    }
    if (_jumpBufferTimer > 0) {
      _jumpBufferTimer = max(0, _jumpBufferTimer - dt);
    }

    // Fire buffered jump if grounded or within coyote window!
    if (_jumpBufferTimer > 0 && _coyoteTimer > 0) {
      _executeJump();
    }

    // 2. Vertical movement with asymmetric fall gravity + apex hang + Parachute Badge glide!
    final prevY = _heroY;
    final bool atApex = !_isGrounded && _heroVy.abs() < 95 && _jumpHeld;
    double grav = _heroVy >= 0 ? _riseGravity : _fallGravity;
    if (atApex) grav *= 0.65;
    if (_wonderMode && _wonderEffectType == WonderEffectType.moonGravity) {
      grav *= 0.74;
    }

    final isParachuting =
        _hasParachuteBadge && _jumpHeld && _heroVy < -40 && !_isGrounded;
    final maxFall = isParachuting ? -155.0 : _terminalFallSpeed;
    _heroVy = (_heroVy - grav * dt).clamp(maxFall, 1100.0);
    _heroY += _heroVy * dt;

    bool landedThisFrame = false;
    WonderPlatform? landedPlat;

    // One-way platform landing check (only when falling downward)
    if (_heroVy <= 0) {
      for (final p in _platforms) {
        if (!p.isSolid) continue;
        final withinX = (_heroX - p.worldX).abs() <= (p.width * 0.5 + 14);
        if (withinX && prevY >= p.worldY - 8 && _heroY <= p.worldY) {
          _heroY = p.worldY;
          _heroVy = 0;
          landedThisFrame = true;
          landedPlat = p;
          if (p.moveType == PlatformMoveType.crumblingCloud && !p.crumbling) {
            p.crumbling = true;
            p.crumbleTimer = 0.78;
          }
          break;
        }
      }
    }

    // Ground floor collision (respecting open water gaps in Lv 2..5!)
    WonderWaterGap? activeGap;
    for (final gap in _waterGaps) {
      if (gap.containsX(_heroX)) {
        activeGap = gap;
        break;
      }
    }

    if (!landedThisFrame && _heroY <= 0) {
      if (activeGap == null) {
        _heroY = 0;
        _heroVy = 0;
        landedThisFrame = true;
        landedPlat = null;
      } else if (_heroY <= -36) {
        // Kid-friendly splash + instant safe respawn on the bank before the gap!
        final splashX = _heroX;
        _heroX = max(48.0, activeGap.startX - 42.0);
        _heroY = 18.0;
        _heroVx = 0;
        _heroVy = 180;
        _hurtTimer = 0.45;
        _invincibleTimer = 1.2;
        _triggerShake(duration: 0.1, intensity: 4.0);
        HapticFeedback.mediumImpact();
        SoundService.instance.playHurt();
        _spawnBurst(splashX, 8, const [
          Color(0xFF38BDF8),
          Color(0xFFBAE6FD),
          Colors.white,
        ], count: 14);
        _popups.add(
          FloatingPopup(
            x: _heroX,
            y: 72,
            text: 'Byur! Lompat!',
            color: const Color(0xFF7DD3FC),
          ),
        );
      }
    }

    if (landedThisFrame) {
      if (!_isGrounded && prevY - _heroY > 6) {
        _heroSquashX = 1.24;
        _heroSquashY = 0.78;
      }
      _isGrounded = true;
      _standingPlatform = landedPlat;
      // Fire buffered jump immediately on landing!
      if (_jumpBufferTimer > 0) {
        _executeJump();
      }
    } else {
      _isGrounded = false;
      _standingPlatform = null;
    }

    // 2b. Check Bouncy Spring Pads
    for (final pad in _bouncePads) {
      final dx = (_heroX - pad.worldX).abs();
      if (dx < pad.width * 0.56 &&
          _heroY >= pad.worldY &&
          _heroY <= pad.worldY + 28 &&
          _heroVy <= 40) {
        pad.compressTimer = 0.28;
        _heroVy = _wonderMode ? pad.launchVelocity * 1.1 : pad.launchVelocity;
        _isGrounded = false;
        _standingPlatform = null;
        _coyoteTimer = 0;
        _heroSquashX = 0.72;
        _heroSquashY = 1.34;
        _triggerShake(duration: 0.09, intensity: 3.5);
        HapticFeedback.mediumImpact();
        SoundService.instance.playBoing();
        _spawnBurst(pad.worldX, pad.worldY + 24, const [
          Color(0xFFFB7185),
          Color(0xFFFDE047),
          Colors.white,
        ], count: 10);
        _popups.add(
          FloatingPopup(
            x: pad.worldX,
            y: pad.worldY + 56,
            text: 'BOING! ↑',
            color: const Color(0xFFFDE047),
          ),
        );
      }
    }

    // 2c. Check Sky Boost Rings (launches hero forward & up!)
    for (final ring in _boostRings) {
      if (ring.cooldown > 0) continue;
      final dx = _heroX - ring.worldX;
      final dy = (_heroY + 34) - ring.worldY;
      if (dx * dx + dy * dy < 42 * 42) {
        ring.cooldown = 0.9;
        _heroVx = _facingRight ? ring.boostVx : -ring.boostVx;
        _heroVy = ring.boostVy;
        _isGrounded = false;
        _standingPlatform = null;
        _heroSquashX = 1.28;
        _heroSquashY = 0.76;
        final bonus = _wonderMode ? 6 : 3;
        _coinsEarned += bonus;
        _triggerShake(duration: 0.1, intensity: 4.0);
        HapticFeedback.mediumImpact();
        SoundService.instance.playBoost();
        _spawnBurst(ring.worldX, ring.worldY, const [
          Color(0xFF38BDF8),
          Color(0xFFFDE047),
          Colors.white,
        ], count: 16);
        _popups.add(
          FloatingPopup(
            x: ring.worldX,
            y: ring.worldY + 36,
            text: 'TURBO! +$bonus ★',
            color: const Color(0xFF38BDF8),
          ),
        );
      }
    }

    // 2d. Check Crystal Spikes (ground/platform hazards in Lv 2..5)
    if (_invincibleTimer <= 0 && !_isMegaHero) {
      for (final sp in _spikes) {
        final dx = (_heroX - sp.worldX).abs();
        final dy = _heroY - sp.worldY;
        if (dx < sp.width * 0.46 && dy >= -6 && dy <= 22) {
          if (_shieldReady) {
            _shieldReady = false;
            _invincibleTimer = 1.25;
            _heroVy = 360;
            SoundService.instance.playBoing();
            _popups.add(
              FloatingPopup(
                x: _heroX,
                y: _heroY + 74,
                text: '🛡️ PERISAI!',
                color: const Color(0xFF67E8F9),
              ),
            );
            break;
          }
          _hurtTimer = 0.50;
          _invincibleTimer = 1.25;
          _heroVx = _heroX < sp.worldX ? -220 : 220;
          _heroVy = 320;
          _isGrounded = false;
          _standingPlatform = null;
          _heroSquashX = 1.20;
          _heroSquashY = 0.82;
          _triggerShake(duration: 0.1, intensity: 4.5);
          HapticFeedback.heavyImpact();
          SoundService.instance.playHurt();
          _spawnBurst(sp.worldX, sp.worldY + 18, const [
            Color(0xFFFCA5A5),
            Color(0xFFEF4444),
            Color(0xFFFDE047),
          ], count: 10);
          _popups.add(
            FloatingPopup(
              x: _heroX,
              y: _heroY + 74,
              text: 'Awas Duri!',
              color: const Color(0xFFFCA5A5),
            ),
          );
          break;
        }
      }
    }

    // Relax squash & stretch smoothly back to 1.0
    _heroSquashX = ui.lerpDouble(_heroSquashX, 1.0, (dt * 12).clamp(0.0, 1.0))!;
    _heroSquashY = ui.lerpDouble(_heroSquashY, 1.0, (dt * 12).clamp(0.0, 1.0))!;

    if (_hurtTimer > 0) _hurtTimer = max(0, _hurtTimer - dt);
    if (_invincibleTimer > 0) _invincibleTimer = max(0, _invincibleTimer - dt);

    // Proper game animation state machine: hurt > jump > walk > idle
    final HeroAnimState nextState;
    if (_hurtTimer > 0) {
      nextState = HeroAnimState.hurt;
    } else if (!_isGrounded) {
      nextState = HeroAnimState.jump;
    } else if (_heroVx.abs() > 16) {
      nextState = HeroAnimState.walk;
    } else {
      nextState = HeroAnimState.idle;
    }

    if (nextState != _heroAnimState) {
      _heroAnimState = nextState;
      _stateAnimTime = 0;
    }

    switch (_heroAnimState) {
      case HeroAnimState.hurt:
        _stateAnimTime += dt * 8.0;
        _animFrame = _stateAnimTime.floor() % 4;
      case HeroAnimState.jump:
        // Map vertical velocity cleanly across the 4 jump frames (takeoff -> rise -> apex -> fall)
        if (_heroVy > 340) {
          _animFrame = 0;
        } else if (_heroVy > 80) {
          _animFrame = 1;
        } else if (_heroVy > -160) {
          _animFrame = 2;
        } else {
          _animFrame = 3;
        }
      case HeroAnimState.walk:
        final speedFactor = (_heroVx.abs() / _moveSpeed).clamp(0.45, 1.2);
        _stateAnimTime += dt * 11.0 * speedFactor;
        _animFrame = _stateAnimTime.floor() % 8;
      case HeroAnimState.idle:
        _stateAnimTime += dt * 4.5;
        _animFrame = _stateAnimTime.floor() % 4;
    }

    // 3. Check '?' answer block head-bonks (when jumping upward)
    final heroHeadY = _heroY + 62;
    for (final block in _blocks) {
      if (block.bounceOffset > 0) {
        block.bounceOffset = max(0, block.bounceOffset - dt * 110);
      }
      if (block.shakeTimer > 0) {
        block.shakeTimer = max(0, block.shakeTimer - dt);
      }

      if (_heroVy > 0 && !block.solved) {
        final dx = (_heroX - block.worldX).abs();
        final blockBottom = block.worldY - block.height / 2;
        final blockTop = block.worldY + block.height / 2;
        if (dx < block.width * 0.52 &&
            heroHeadY >= blockBottom &&
            heroHeadY <= blockTop + 18) {
          _heroVy = -140; // bounce down gently
          _onBlockBonked(block);
        }
      }
    }

    // 4. Update active question zone based on heroX
    final computedZone =
        ((_heroX + 80) ~/ _zoneWidth).clamp(0, _questions.length - 1);
    if (computedZone != _activeZone && _openedGates.contains(_activeZone)) {
      _activeZone = computedZone;
      _showHint = false;
      _statusBanner = null;
      _scratchStrokes.clear();
      // Recharge Bubble Shield badge on each new zone!
      if (widget.appState.equippedBadgeId == 'badge_shield') {
        _shieldReady = true;
      }
    }

    // 4.5 Smooth Pixel Pet Companion follow!
    final petTargetX = _heroX + (_facingRight ? -46.0 : 46.0);
    final petBlend = 1.0 - exp(-7.5 * dt);
    _petX = ui.lerpDouble(_petX, petTargetX, petBlend)!;
    _petY = ui.lerpDouble(_petY, max(0.0, _heroY), petBlend)!;

    // 5. Collect coins (with smooth Magnet Badge physical pull!)
    for (final c in _coins) {
      if (c.collected) continue;
      var dx = _heroX - c.worldX;
      var dy = (_heroY + 34) - c.worldY;
      var distSq = dx * dx + dy * dy;

      // Magnet pulls nearby coins smoothly flying toward hero!
      if (_hasMagnetBadge && distSq < 190 * 190 && distSq > 36 * 36) {
        final dist = sqrt(distSq);
        final pullSpeed = 480.0 * dt;
        c.worldX += (dx / dist) * pullSpeed;
        c.worldY += (dy / dist) * pullSpeed;
        dx = _heroX - c.worldX;
        dy = (_heroY + 34) - c.worldY;
        distSq = dx * dx + dy * dy;
      }

      if (distSq < 38 * 38) {
        c.collected = true;
        final bonus = _wonderMode ? 2 : 1;
        _coinsEarned += bonus;
        HapticFeedback.selectionClick();
        SoundService.instance.playCoin();
        _spawnBurst(c.worldX, c.worldY, const [
          Color(0xFFFDE047),
          Color(0xFFF59E0B),
          Colors.white,
        ], count: 7);
        _popups.add(
          FloatingPopup(
            x: c.worldX,
            y: c.worldY + 20,
            text: '+$bonus',
            color: const Color(0xFFFDE047),
          ),
        );
      }
    }

    // 5b. Collect 3 Secret Stage Crystal Coins (💎)
    for (final c in _crystalCoins) {
      if (c.collected) continue;
      final dx = _heroX - c.worldX;
      final dy = (_heroY + 34) - c.worldY;
      if (dx * dx + dy * dy < 46 * 46) {
        c.collected = true;
        _crystalsCollected++;
        _coinsEarned += 10;
        HapticFeedback.mediumImpact();
        SoundService.instance.playBoost();
        _spawnBurst(c.worldX, c.worldY, const [
          Color(0xFF67E8F9),
          Color(0xFFA855F7),
          Color(0xFFFDE047),
          Colors.white,
        ], count: 20);
        _popups.add(
          FloatingPopup(
            x: c.worldX,
            y: c.worldY + 30,
            text: '💎 KRISTAL $_crystalsCollected/3! +10',
            color: const Color(0xFF67E8F9),
            life: 1.4,
          ),
        );
      }
    }

    // 6. Collect Wonder Flower
    for (final f in _flowers) {
      if (f.collected) continue;
      final dx = _heroX - f.worldX;
      final dy = (_heroY + 34) - f.worldY;
      if (dx * dx + dy * dy < 48 * 48) {
        f.collected = true;
        _activateWonderMode(f.worldX, f.worldY);
      }
    }

    // Wonder mode countdown + Coin Rain Wonder Effect spawner!
    if (_wonderMode) {
      _wonderTimer -= dt;
      if (_wonderEffectType == WonderEffectType.coinRain) {
        _coinRainTimer -= dt;
        if (_coinRainTimer <= 0) {
          _coinRainTimer = 0.48;
          _coins.add(
            WonderCoin(
              worldX: _heroX + 80 + _rng.nextDouble() * 240,
              worldY: 70 + _rng.nextDouble() * 120,
            ),
          );
        }
      }
      if (_wonderTimer <= 0) {
        _wonderMode = false;
        _wonderTimer = 0;
        if (!_bossActive) {
          SoundService.instance.setWonderBgm(false);
        }
      }
    }

    // 7. Update patrolling enemies (slime, beach crab, & flying cloud bird)
    for (final s in _slimes) {
      if (s.squashed) {
        s.squashTimer = max(0, s.squashTimer - dt);
        continue;
      }
      s.worldX += s.speed * dt;
      if (s.worldX < s.minX) {
        s.worldX = s.minX;
        s.speed = s.speed.abs();
      } else if (s.worldX > s.maxX) {
        s.worldX = s.maxX;
        s.speed = -s.speed.abs();
      }

      final enemyY = s.currentY(_time);
      final dx = (_heroX - s.worldX).abs();
      final dyFromEnemy = _heroY - enemyY;
      if (dx < 34) {
        if (_heroVy < -20 && dyFromEnemy > 14 && dyFromEnemy < 68) {
          // Mario stomp!
          s.squashed = true;
          s.squashTimer = 0.55;
          _heroVy = 480;
          final stompCoins = s.type == WonderEnemyType.cloudBird ? 3 : 2;
          _coinsEarned += stompCoins;
          HapticFeedback.lightImpact();
          SoundService.instance.playBoing();
          _spawnBurst(s.worldX, enemyY + 30, const [
            Color(0xFF34D399),
            Color(0xFFFDE047),
            Colors.white,
          ], count: 10);
          _popups.add(
            FloatingPopup(
              x: s.worldX,
              y: enemyY + 65,
              text: 'BOING! +$stompCoins',
              color: const Color(0xFF6EE7B7),
            ),
          );
        } else if (dyFromEnemy.abs() < 28 && _invincibleTimer <= 0) {
          if (_isMegaHero) {
            s.squashed = true;
            s.squashTimer = 0.55;
            _coinsEarned += 3;
            SoundService.instance.playBoost();
            _popups.add(
              FloatingPopup(
                x: s.worldX,
                y: enemyY + 65,
                text: '🚀 MEGA! +3',
                color: const Color(0xFFFDE047),
              ),
            );
            continue;
          }
          if (_shieldReady) {
            _shieldReady = false;
            _invincibleTimer = 1.25;
            _heroVy = 320;
            SoundService.instance.playBoing();
            _popups.add(
              FloatingPopup(
                x: _heroX,
                y: _heroY + 78,
                text: '🛡️ PERISAI!',
                color: const Color(0xFF67E8F9),
              ),
            );
            continue;
          }
          // Trigger proper hurt state + playful knockback + brief invincibility
          _hurtTimer = 0.55;
          _invincibleTimer = 1.25;
          _heroVx = _heroX < s.worldX ? -260 : 260;
          _heroVy = 290;
          _heroSquashX = 1.22;
          _heroSquashY = 0.80;
          HapticFeedback.heavyImpact();
          SoundService.instance.playHurt();
          _spawnBurst(_heroX, _heroY + 40, const [
            Color(0xFFFCA5A5),
            Color(0xFFEF4444),
            Colors.white,
          ], count: 8);
          _popups.add(
            FloatingPopup(
              x: _heroX,
              y: _heroY + 78,
              text: 'Aduh!',
              color: const Color(0xFFFCA5A5),
            ),
          );
        }
      }
    }

    // 7.5 Interactive Stage 5 Boss Battle (Duel Guardian Pulau!)
    if (_isBossStage) {
      _updateBossBattle(dt);
    }

    // 8. Check Treasure Chest goal (locked in Lv 5 until Boss is defeated!)
    if (!_goalReached &&
        _openedGates.length == _questions.length &&
        (!_isBossStage || _bossHp <= 0) &&
        (_heroX - _goalX).abs() < 48) {
      _goalReached = true;
      HapticFeedback.mediumImpact();
      SoundService.instance.playVictory();
      _spawnBurst(_goalX, 60, const [
        Color(0xFFFDE047),
        Color(0xFFEC4899),
        Color(0xFF38BDF8),
        Color(0xFF34D399),
      ], count: 32);
      _popups.add(
        FloatingPopup(
          x: _goalX,
          y: 110,
          text: _isBossStage ? 'JUARA PULAU! ★' : 'HARTA DITEMUKAN! ★',
          color: const Color(0xFFFDE047),
          life: 1.5,
        ),
      );
      Future.delayed(const Duration(milliseconds: 950), _finishStage);
    }

    // 9. Update particles & popups
    for (int i = _particles.length - 1; i >= 0; i--) {
      final p = _particles[i];
      p.life -= dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy -= 520 * dt;
      if (p.life <= 0) _particles.removeAt(i);
    }
    for (int i = _popups.length - 1; i >= 0; i--) {
      final pop = _popups[i];
      pop.life -= dt * 0.9;
      pop.y += dt * 48;
      if (pop.life <= 0) _popups.removeAt(i);
    }

    // 9.5 Equipped Coin Shop hero trail (smooth ribbon history + shaped sparkles!)
    final trailId = widget.appState.equippedTrailId;
    if (trailId == 'rainbow_trail') {
      if (_heroVx.abs() > 20 || !_isGrounded) {
        _heroTrailHistory.add(Offset(_heroX, _heroY));
        if (_heroTrailHistory.length > 14) _heroTrailHistory.removeAt(0);
      } else if (_heroTrailHistory.isNotEmpty) {
        _heroTrailHistory.removeAt(0);
      }
    } else if (_heroTrailHistory.isNotEmpty) {
      _heroTrailHistory.clear();
    }

    if (trailId != 'none' && (_heroVx.abs() > 35 || !_isGrounded)) {
      _trailSpawnTimer -= dt;
      if (_trailSpawnTimer <= 0) {
        _trailSpawnTimer = trailId == 'rainbow_trail' ? 0.08 : 0.055;
        final trailColors = switch (trailId) {
          'star_trail' => const [
              Color(0xFFFDE047),
              Color(0xFFF59E0B),
              Colors.white,
            ],
          'rainbow_trail' => const [
              Color(0xFFEF4444),
              Color(0xFFF59E0B),
              Color(0xFF10B981),
              Color(0xFF38BDF8),
              Color(0xFFA855F7),
            ],
          'ice_trail' => const [
              Color(0xFF67E8F9),
              Color(0xFF06B6D4),
              Color(0xFFE0F2FE),
            ],
          'crown_aura' => const [
              Color(0xFFFDE047),
              Color(0xFFA855F7),
              Colors.white,
            ],
          _ => const [Color(0xFFFDE047)],
        };
        final shape = switch (trailId) {
          'star_trail' || 'crown_aura' => ParticleShape.star,
          'ice_trail' => ParticleShape.diamond,
          _ => ParticleShape.star,
        };
        _particles.add(
          WonderParticle(
            x: _heroX + (_facingRight ? -18 : 18) + (_rng.nextDouble() - 0.5) * 10,
            y: _heroY + 14 + _rng.nextDouble() * 24,
            vx: -_heroVx * 0.18 + (_rng.nextDouble() - 0.5) * 24,
            vy: 24 + _rng.nextDouble() * 40,
            color: trailColors[_rng.nextInt(trailColors.length)],
            size: 4.5 + _rng.nextDouble() * 3.0,
            life: 0.44 + _rng.nextDouble() * 0.24,
            shape: shape,
            rotation: _rng.nextDouble() * pi,
          ),
        );
      }
    }

    // 10. Butter-smooth exponential look-ahead camera follow
    final lookAhead = _facingRight ? 55.0 : -35.0;
    final desiredCamera = (_heroX - 180 + lookAhead).clamp(0.0, _goalX - 160);
    final camBlend = 1.0 - exp(-8.0 * dt);
    _cameraX = ui.lerpDouble(_cameraX, desiredCamera, camBlend)!;
  }

  void _updateBossBattle(double dt) {
    if (_gatePositions.isEmpty) return;
    final arenaLeft = _gatePositions.last + 45.0;
    final arenaRight = _goalX - 95.0;

    if (_bossHitFlashTimer > 0) {
      _bossHitFlashTimer = max(0, _bossHitFlashTimer - dt);
    }

    // Activate boss battle once hero steps past the final gate!
    if (!_bossActive &&
        _bossHp > 0 &&
        _openedGates.length == _questions.length &&
        _heroX >= arenaLeft) {
      _bossActive = true;
      _bossPhase = BossPhase.patrol;
      _bossStateTimer = 1.6;
      SoundService.instance.setWonderBgm(true);
      _statusBanner = '👑 DUEL GUARDIAN! Injak kepalanya atau ambil ⭐ di atas!';
      _statusBannerColor = const Color(0xFF9333EA);
      _bannerTimer = 4.2;
      _triggerShake(duration: 0.14, intensity: 4.5);
    }

    if (!_bossActive || _bossHp <= 0) return;

    // Keep hero focused inside the Boss Arena while duel is active
    if (_heroX < arenaLeft - 12) {
      _heroX = arenaLeft - 12;
      if (_heroVx < 0) _heroVx = 0;
    }

    final baseSpeed = _bossArchetype == BossArchetype.giantCrabKing
        ? 165.0
        : (_bossArchetype == BossArchetype.skyCloudDragon ? 145.0 : 115.0);
    final speed = _bossHp == 1
        ? baseSpeed + 70.0
        : (_bossHp == 2 ? baseSpeed + 35.0 : baseSpeed);
    _bossStateTimer -= dt;

    switch (_bossPhase) {
      case BossPhase.patrol:
        _bossX += _bossVx.sign * speed * dt;
        _bossY = switch (_bossArchetype) {
          BossArchetype.giantCrabKing => 4.0 + sin(_time * 12.0).abs() * 8.0,
          BossArchetype.skyCloudDragon => 92.0 + sin(_time * 4.5) * 24.0,
          BossArchetype.crystalGuardian => 58.0 + sin(_time * 4.0) * 18.0,
        };
        if (_bossX <= arenaLeft + 80) {
          _bossX = arenaLeft + 80;
          _bossVx = speed;
        } else if (_bossX >= arenaRight) {
          _bossX = arenaRight;
          _bossVx = -speed;
        }
        _bossFacingLeft = _heroX < _bossX;
        if (_bossStateTimer <= 0) {
          _bossPhase = BossPhase.telegraph;
          _bossStateTimer = 0.58;
        }
        break;

      case BossPhase.telegraph:
        _bossFacingLeft = _heroX < _bossX;
        if (_bossStateTimer <= 0) {
          _bossAttackCount++;
          if (_bossAttackCount.isOdd) {
            // Attack 1: Shockwave Orb Barrage
            final dir = _heroX < _bossX ? -1.0 : 1.0;
            final orbSpeed = _bossHp == 1 ? 235.0 : 195.0;
            _bossProjectiles.add(
              WonderBossProjectile(
                x: _bossX + dir * 32,
                y: 26,
                vx: dir * orbSpeed,
              ),
            );
            if (_bossHp <= 2) {
              // Phase 2 & 3: Second arcing orb!
              _bossProjectiles.add(
                WonderBossProjectile(
                  x: _bossX + dir * 32,
                  y: 62,
                  vx: dir * (orbSpeed * 0.82),
                  vy: 140,
                ),
              );
            }
            SoundService.instance.playWonder();
            _bossPhase = _bossAttackCount % 2 == 0
                ? BossPhase.stunned
                : BossPhase.patrol;
            _bossStateTimer = _bossPhase == BossPhase.stunned ? 2.8 : 1.5;
          } else {
            // Attack 2: Ground Slam Leap -> lands dizzy (vulnerable!)
            _bossPhase = BossPhase.slam;
            _bossVy = 460;
            _bossStateTimer = 2.0;
            SoundService.instance.playJump();
          }
        }
        break;

      case BossPhase.slam:
        _bossVy -= 1450 * dt;
        _bossY += _bossVy * dt;
        // Gently track toward hero horizontally while leaping
        final trackDir = (_heroX - _bossX).clamp(-120.0, 120.0);
        _bossX = (_bossX + trackDir * dt * 1.1).clamp(arenaLeft + 80, arenaRight);
        if (_bossY <= 0) {
          _bossY = 0;
          _bossVy = 0;
          _triggerShake(duration: 0.16, intensity: 6.0);
          SoundService.instance.playBoing();
          // Emit low shockwave orbs both ways
          _bossProjectiles.addAll([
            WonderBossProjectile(x: _bossX - 28, y: 20, vx: -185),
            WonderBossProjectile(x: _bossX + 28, y: 20, vx: 185),
          ]);
          _spawnBurst(_bossX, 14, const [
            Color(0xFFA855F7),
            Color(0xFFFDE047),
            Colors.white,
          ], count: 14);
          // Enter Stunned window & spawn a Magic Counter Star on the sky deck!
          _bossPhase = BossPhase.stunned;
          _bossStateTimer = 2.8;
          _bossStars
            ..clear()
            ..add(WonderBossStar(x: _gatePositions.last + 300, y: 148));
        }
        break;

      case BossPhase.stunned:
        _bossY = max(0, _bossY - 220 * dt);
        if (_bossStateTimer <= 0) {
          _bossPhase = BossPhase.patrol;
          _bossStateTimer = _bossHp == 1 ? 1.2 : 1.6;
        }
        break;

      case BossPhase.waiting:
      case BossPhase.defeated:
        break;
    }

    // Update & check Boss Projectiles
    for (int i = _bossProjectiles.length - 1; i >= 0; i--) {
      final p = _bossProjectiles[i];
      p.x += p.vx * dt;
      if (p.vy != 0) {
        p.vy -= 480 * dt;
        p.y += p.vy * dt;
        if (p.y < 18) {
          p.y = 18;
          p.vy = 210; // gentle bounce
        }
      }
      if (p.x < arenaLeft - 60 || p.x > _goalX + 80) {
        _bossProjectiles.removeAt(i);
        continue;
      }
      if (_invincibleTimer <= 0) {
        final dx = (_heroX - p.x).abs();
        final dy = ((_heroY + 30) - p.y).abs();
        if (dx < p.radius + 16 && dy < p.radius + 22) {
          _bossProjectiles.removeAt(i);
          _hurtHeroFromBoss(p.x, 'Aduh!');
        }
      }
    }

    // Check Magic Counter Star pickup (blasts Boss from afar!)
    for (final star in _bossStars) {
      if (star.collected) continue;
      final dx = (_heroX - star.x).abs();
      final dy = ((_heroY + 34) - star.y).abs();
      if (dx < 34 && dy < 38) {
        star.collected = true;
        _spawnBurst(star.x, star.y, const [
          Color(0xFFFDE047),
          Color(0xFF38BDF8),
          Colors.white,
        ], count: 16);
        _damageBoss('SINAR BINTANG! -1 ❤️');
        return;
      }
    }

    // Check Hero Stomp vs Side Hit on Boss
    final dxBoss = (_heroX - _bossX).abs();
    final dyBoss = _heroY - _bossY;
    if (dxBoss < 50) {
      if (_heroVy < -10 && dyBoss > 26 && dyBoss < 96) {
        // Mario Stomp on Guardian's head!
        _heroVy = 540;
        _isGrounded = false;
        _standingPlatform = null;
        _damageBoss('INJAKAN HEBAT! -1 ❤️');
      } else if (dyBoss.abs() < 46 && _invincibleTimer <= 0 && _bossHitFlashTimer <= 0) {
        _hurtHeroFromBoss(_bossX, 'Awas Boss!');
      }
    }
  }

  void _hurtHeroFromBoss(double hazardX, String msg) {
    _hurtTimer = 0.50;
    _invincibleTimer = 1.3;
    _heroVx = _heroX < hazardX ? -240 : 240;
    _heroVy = 280;
    _heroSquashX = 1.22;
    _heroSquashY = 0.80;
    _triggerShake(duration: 0.1, intensity: 4.5);
    HapticFeedback.heavyImpact();
    SoundService.instance.playHurt();
    _spawnBurst(_heroX, _heroY + 36, const [
      Color(0xFFFCA5A5),
      Color(0xFFEF4444),
      Colors.white,
    ], count: 10);
    _popups.add(
      FloatingPopup(
        x: _heroX,
        y: _heroY + 76,
        text: msg,
        color: const Color(0xFFFCA5A5),
      ),
    );
  }

  void _damageBoss(String popupText) {
    if (_bossHp <= 0) return;
    _bossHp--;
    _bossHitFlashTimer = 0.55;
    _triggerShake(duration: 0.16, intensity: 6.5);
    HapticFeedback.mediumImpact();
    _spawnBurst(_bossX, _bossY + 54, const [
      Color(0xFFFDE047),
      Color(0xFFE879F9),
      Colors.white,
    ], count: 22);
    _popups.add(
      FloatingPopup(
        x: _bossX,
        y: _bossY + 98,
        text: popupText,
        color: const Color(0xFFFDE047),
        life: 1.3,
      ),
    );

    if (_bossHp <= 0) {
      _bossPhase = BossPhase.defeated;
      _bossProjectiles.clear();
      _bossStars.clear();
      _coinsEarned += 50;
      SoundService.instance.playVictory();
      if (!_wonderMode) {
        SoundService.instance.setWonderBgm(false);
      }
      _spawnBurst(_bossX, _bossY + 50, const [
        Color(0xFFFDE047),
        Color(0xFFEC4899),
        Color(0xFF38BDF8),
        Color(0xFF34D399),
      ], count: 36);
      _statusBanner = '🏆 GUARDIAN PULAU KALAH! (+50 Koin) Buka Peti Harta!';
      _statusBannerColor = AppTheme.emerald;
      _bannerTimer = 4.5;
    } else {
      SoundService.instance.playBoost();
      _bossPhase = BossPhase.patrol;
      _bossStateTimer = _bossHp == 1 ? 1.1 : 1.4;
      _statusBanner = _bossHp == 1
          ? '🔥 GUARDIAN MARAH! Tinggal 1 ❤️ lagi!'
          : '💥 KENA! Guardian sisa $_bossHp ❤️!';
      _statusBannerColor = const Color(0xFFEA580C);
      _bannerTimer = 2.6;
    }
  }

  void _onBlockBonked(WonderAnswerBlock block) {
    if (_openedGates.contains(block.zoneIndex)) return;

    block.hit = true;
    if (block.isCorrect) {
      block.solved = true;
      block.bounceOffset = 22;
      _openedGates.add(block.zoneIndex);

      if (!_zoneHadMistake.contains(block.zoneIndex)) {
        _firstTryCorrect++;
        _streak++;
      }

      final reward = _wonderMode ? 10 : 5;
      _coinsEarned += reward;
      HapticFeedback.lightImpact();
      SoundService.instance.playCorrect();

      _spawnBurst(block.worldX, block.worldY + 20, const [
        Color(0xFF34D399),
        Color(0xFFFDE047),
        Colors.white,
      ], count: 16);

      _popups.add(
        FloatingPopup(
          x: block.worldX,
          y: block.worldY + 55,
          text: _wonderMode ? 'WONDER! +$reward ★' : 'BENAR! +$reward ★',
          color: const Color(0xFF6EE7B7),
          life: 1.2,
        ),
      );

      final isLast = block.zoneIndex == _questions.length - 1;
      _statusBanner = isLast
          ? 'Hebat! Gerbang terbuka — lari ke Peti Harta!'
          : 'Benar! Gerbang terbuka — lanjut ke kanan →';
      _statusBannerColor = AppTheme.emerald;
      _bannerTimer = 2.8;

      // Auto-spawn a Wonder Flower nearby when streak reaches 3!
      if (_streak == 3 && !_wonderMode) {
        _flowers.add(
          WonderFlowerItem(
            worldX: _gatePositions[block.zoneIndex] + 70,
            worldY: 165,
          ),
        );
      }
    } else {
      block.shakeTimer = 0.35;
      _zoneHadMistake.add(block.zoneIndex);
      widget.appState.recordMistake(
        _questions[block.zoneIndex],
        topicTitle: widget.topic.title,
      );
      _streak = 0;
      HapticFeedback.heavyImpact();
      SoundService.instance.playWrong();
      _showHint = true;
      _statusBanner = 'Hampir! Lihat petunjuk lalu coba blok lain ya.';
      _statusBannerColor = AppTheme.coral;
      _bannerTimer = 3.0;
      _popups.add(
        FloatingPopup(
          x: block.worldX,
          y: block.worldY + 46,
          text: 'Coba lagi!',
          color: const Color(0xFFFCA5A5),
        ),
      );
    }
  }

  void _activateWonderMode(double x, double y) {
    _wonderMode = true;
    _wonderTimer = 14.0;
    _coinRainTimer = 0.2;
    _wonderEffectType =
        WonderEffectType.values[_rng.nextInt(WonderEffectType.values.length)];
    _coinsEarned += 5;
    HapticFeedback.mediumImpact();
    SoundService.instance.playWonder();
    SoundService.instance.setWonderBgm(true);
    _spawnBurst(x, y, const [
      Color(0xFFFDE047),
      Color(0xFFEC4899),
      Color(0xFFA855F7),
      Color(0xFF38BDF8),
    ], count: 24);
    final (popupTitle, bannerMsg) = switch (_wonderEffectType) {
      WonderEffectType.moonGravity => (
          '🎈 GRAVITASI BULAN!',
          '🎈 WONDER: Gravitasi Bulan! Lompat super tinggi & koin 2x!',
        ),
      WonderEffectType.coinRain => (
          '🌟 HUJAN KOIN!',
          '🌟 WONDER: Hujan Bintang Koin dari langit! Tangkap semuanya!',
        ),
      WonderEffectType.megaHero => (
          '🚀 MEGA HERO!',
          '🚀 WONDER: Mode Mega Hero! Membesar & kebal menabrak musuh!',
        ),
    };
    _popups.add(
      FloatingPopup(
        x: x,
        y: y + 40,
        text: popupTitle,
        color: const Color(0xFFFDE047),
        life: 1.5,
      ),
    );
    _statusBanner = bannerMsg;
    _statusBannerColor = const Color(0xFF9333EA);
    _bannerTimer = 3.2;
  }

  int _computeStars() {
    final ratio = _firstTryCorrect / _questions.length;
    if (ratio >= 0.85) return 3;
    if (ratio >= 0.6) return 2;
    return 1;
  }

  Future<void> _finishStage() async {
    if (_finished || !mounted) return;
    final elapsed = DateTime.now().difference(_startedAt).inSeconds;
    final stars = _computeStars();
    await widget.appState.recordSession(
      SessionRecord(
        id: '${DateTime.now().millisecondsSinceEpoch}',
        timestamp: DateTime.now(),
        gradeId: widget.topic.gradeId,
        topicId: widget.topic.id,
        stageNumber: widget.stageNumber,
        totalQuestions: _questions.length,
        correctAnswers: _firstTryCorrect,
        durationSeconds: elapsed < 1 ? 1 : elapsed,
        starsEarned: stars,
        hintsUsed: _hintsUsed,
      ),
      wonderCoinsEarned: _coinsEarned,
      crystalsCollected: _crystalsCollected,
    );
    if (mounted) {
      setState(() => _finished = true);
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.keyA ||
        key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.keyD) {
      if (event is KeyDownEvent) {
        _heldKeys.add(key);
      } else if (event is KeyUpEvent) {
        _heldKeys.remove(key);
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.keyW) {
      if (event is KeyDownEvent) {
        _triggerJump();
      } else if (event is KeyUpEvent) {
        _releaseJump();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) {
      return _buildVictoryScreen();
    }

    final currentQ = _questions[_activeZone];

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: const Color(0xFF0EA5E9),
        body: SafeArea(
          child: Column(
            children: [
              // Fixed-height Viewport: Game Canvas stays Positioned.fill (100% immune
              // to header/question/hint height changes -> ZERO vertical/bg jump!)
              Expanded(
                child: Stack(
                  children: [
                    if (!_assetsReady)
                      Positioned.fill(
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xFF0EA5E9),
                                Color(0xFF38BDF8),
                                Color(0xFFBAE6FD),
                              ],
                            ),
                          ),
                          child: const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(color: Colors.white),
                                SizedBox(height: 12),
                                Text(
                                  'Memuat Pulau Wonder...',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      Positioned.fill(
                        child: AnimatedBuilder(
                          animation: _paintTick,
                          builder: (context, _) {
                            return CustomPaint(
                              painter: WonderWorldPainter(
                                repaint: _paintTick,
                                spriteSheet: _spriteSheet,
                                characterSheet: _characterSheet,
                                explorerStateSheet: _explorerStateSheet,
                                groundTileset: _groundTileset,
                                skyPlatformTileset: _skyPlatformTileset,
                                propsSheet: _propsSheet,
                                skyBg: _skyBg,
                                gateArchImg: _gateArchImg,
                                grassTreeImg: _grassTreeImg,
                                cloudPlatformImg: _cloudPlatformImg,
                                enemiesSheet: _enemiesSheet,
                                heroGearSheet: _heroGearSheet,
                                petsSheet: _petsSheet,
                                equippedTrailId:
                                    widget.appState.equippedTrailId,
                                equippedGearId: widget.appState.equippedGearId,
                                equippedPetId: widget.appState.equippedPetId,
                                petX: _petX,
                                petY: _petY,
                                shieldActive: _shieldReady,
                                parachuteActive: _hasParachuteBadge &&
                                    _jumpHeld &&
                                    _heroVy < -40 &&
                                    !_isGrounded,
                                magnetActive: _hasMagnetBadge,
                                dashActive: _hasDashBadge,
                                megaHeroActive: _isMegaHero,
                                heroTrailHistory: _heroTrailHistory,
                                biome: _biome,
                                characterIndex:
                                    widget.appState.settings.avatarIndex,
                                heroAnimState: _heroAnimState,
                                animFrame: _animFrame,
                                isHurtFlashing: _hurtTimer > 0 &&
                                    ((_time * 18).floor().isEven),
                                cameraX: _cameraX,
                                heroX: _heroX,
                                heroY: _heroY,
                                heroVx: _heroVx,
                                heroVy: _heroVy,
                                facingRight: _facingRight,
                                heroSquashX: _heroSquashX,
                                heroSquashY: _heroSquashY,
                                time: _time,
                                wonderMode: _wonderMode,
                                wonderTimer: _wonderTimer,
                                primaryColor: widget.topic.primaryColor,
                                accentColor: widget.topic.accentColor,
                                blocks: _blocks,
                                platforms: _platforms,
                                bouncePads: _bouncePads,
                                boostRings: _boostRings,
                                waterGaps: _waterGaps,
                                spikes: _spikes,
                                sceneryProps: _sceneryProps,
                                coins: _coins,
                                crystalCoins: _crystalCoins,
                                slimes: _slimes,
                                flowers: _flowers,
                                particles: _particles,
                                popups: _popups,
                                gatePositions: _gatePositions,
                                arenaStartXs: _arenaStartXs,
                                openedGates: _openedGates,
                                gateOpenProgress: _gateOpenProgress,
                                activeZoneIndex: _activeZone,
                                goalX: _goalX,
                                goalReached: _goalReached,
                                hasBoss: _isBossStage,
                                bossArchetype: _bossArchetype,
                                bossHp: _bossHp,
                                bossMaxHp: _bossMaxHp,
                                bossX: _bossX,
                                bossY: _bossY,
                                bossFacingLeft: _bossFacingLeft,
                                bossPhase: _bossPhase,
                                bossHitFlash: _bossHitFlashTimer > 0 &&
                                    ((_time * 24).floor().isEven),
                                bossProjectiles: _bossProjectiles,
                                bossStars: _bossStars,
                                shakeOffset: _shakeTimer > 0
                                    ? Offset(
                                        sin(_time * 85) *
                                            _shakeIntensity *
                                            (_shakeTimer / 0.12),
                                        cos(_time * 95) *
                                            _shakeIntensity *
                                            0.6 *
                                            (_shakeTimer / 0.12),
                                      )
                                    : Offset.zero,
                              ),
                            );
                          },
                        ),
                      ),

                    // Floating UI Overlay Column (Top Question HUD + Boss Bar + Visual Cloud)
                    Positioned.fill(
                      child: Column(
                        children: [
                          _buildTopHud(currentQ),
                          Expanded(
                            child: Stack(
                              children: [
                    // Boss Health Bar HUD during active Stage 5 Duel!
                    if (_assetsReady && _bossActive && _bossHp > 0)
                      Positioned(
                        top: 10,
                        left: 16,
                        right: 16,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF3B0764)
                                  .withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: const Color(0xFFFDE047),
                                width: 2.0,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black38,
                                  blurRadius: 10,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  switch (_bossArchetype) {
                                    BossArchetype.crystalGuardian =>
                                      '👑 GUARDIAN KRISTAL',
                                    BossArchetype.giantCrabKing =>
                                      '🦀 RAJA KEPITING',
                                    BossArchetype.skyCloudDragon =>
                                      '🦅 RAJA AWAN LANGIT',
                                  },
                                  style: const TextStyle(
                                    color: Color(0xFFFDE047),
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: List.generate(_bossMaxHp, (i) {
                                    final alive = i < _bossHp;
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 2,
                                      ),
                                      child: Icon(
                                        Icons.favorite_rounded,
                                        size: 18,
                                        color: alive
                                            ? const Color(0xFFEF4444)
                                            : Colors.white24,
                                      ),
                                    );
                                  }),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                    // Floating Sky-Cloud Visual Diagram Card (with big easy-to-tap X close button!)
                    if (_assetsReady &&
                        currentQ.visual.type != MathVisualType.none)
                      Positioned(
                        top: 10,
                        right: 12,
                        child: _showVisualCloud
                            ? ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 256),
                                child: Container(
                                  padding: const EdgeInsets.fromLTRB(10, 8, 8, 10),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.96),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: const Color(0xFF38BDF8),
                                      width: 2.2,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Colors.black26,
                                        blurRadius: 12,
                                        offset: Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => setState(
                                          () => _showVisualCloud = false,
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.cloud_rounded,
                                              size: 16,
                                              color: AppTheme.oceanMid,
                                            ),
                                            const SizedBox(width: 5),
                                            const Expanded(
                                              child: Text(
                                                'Gambar Soal',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w900,
                                                  color: AppTheme.inkDark,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              width: 30,
                                              height: 30,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFF1F5F9),
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: const Color(0xFFCBD5E1),
                                                ),
                                              ),
                                              child: const Icon(
                                                Icons.close_rounded,
                                                size: 18,
                                                color: AppTheme.inkDark,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      GestureDetector(
                                        onTap: () => _openVisualZoom(currentQ),
                                        child: Stack(
                                          children: [
                                            MathVisualWidget(
                                              spec: currentQ.visual,
                                              accentColor:
                                                  widget.topic.primaryColor,
                                            ),
                                            Positioned(
                                              right: 6,
                                              bottom: 6,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 7,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.58),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: const Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons.zoom_in_rounded,
                                                      size: 13,
                                                      color: Colors.white,
                                                    ),
                                                    SizedBox(width: 2),
                                                    Text(
                                                      'Zoom',
                                                      style: TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : GestureDetector(
                                onTap: () =>
                                    setState(() => _showVisualCloud = true),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.95),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: const Color(0xFF38BDF8),
                                      width: 2,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Colors.black12,
                                        blurRadius: 8,
                                        offset: Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.cloud_rounded,
                                        size: 16,
                                        color: AppTheme.oceanMid,
                                      ),
                                      SizedBox(width: 5),
                                      Text(
                                        'Lihat Gambar',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.inkDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                      ),

                    // Floating status & hint banner anchored on LEFT (never collides with top-right visual card!)
                    if (_statusBanner != null || _showHint)
                      Positioned(
                        top: 10,
                        left: 12,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: (MediaQuery.of(context).size.width * 0.52)
                                .clamp(180.0, 320.0),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_statusBanner != null)
                                GestureDetector(
                                  onTap: () => setState(() {
                                    _statusBanner = null;
                                    _bannerTimer = 0;
                                  }),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _statusBannerColor
                                          .withValues(alpha: 0.94),
                                      borderRadius: BorderRadius.circular(14),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Colors.black26,
                                          blurRadius: 8,
                                          offset: Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      _statusBanner!,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              if (_showHint) ...[
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFFBEB)
                                        .withValues(alpha: 0.96),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppTheme.amber),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.lightbulb_rounded,
                                        color: AppTheme.amber,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          currentQ.hint,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.inkDark,
                                          ),
                                        ),
                                      ),
                                      GestureDetector(
                                        onTap: () =>
                                            setState(() => _showHint = false),
                                        child: const Icon(
                                          Icons.close_rounded,
                                          size: 16,
                                          color: AppTheme.inkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Kid-friendly Arcade Controls Bar
              _buildControlsBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopHud(MathQuestion currentQ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: BoxDecoration(
        color: _wonderMode ? const Color(0xFF3B0764) : Colors.white,
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(
                  Icons.arrow_back_rounded,
                  color: _wonderMode ? Colors.white : AppTheme.inkDark,
                ),
                visualDensity: VisualDensity.compact,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Wonder 2.5D • Lv ${widget.stageNumber} (${_biome.name})',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _wonderMode
                            ? const Color(0xFFFDE047)
                            : widget.topic.primaryColor,
                      ),
                    ),
                    Text(
                      _activeZone < _arenaStartXs.length &&
                              _heroX < _arenaStartXs[_activeZone] - 20
                          ? 'Zona ${_activeZone + 1} • Jelajahi platform ke Arena Soal →'
                          : 'Soal ${_activeZone + 1} / ${_questions.length} • Sundul blok jawaban!',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _wonderMode ? Colors.white70 : AppTheme.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              // Coin pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded, size: 16, color: AppTheme.amber),
                    const SizedBox(width: 4),
                    Text(
                      '$_coinsEarned',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              // Scratchpad ("Papan Coret-Coret") button
              IconButton(
                tooltip: 'Papan Coret-Coret',
                onPressed: () {
                  _joystickAxis = 0;
                  _heldKeys.clear();
                  SoundService.instance.playTap();
                  MathScratchpadSheet.show(
                    context,
                    questionPrompt: currentQ.prompt,
                    strokes: _scratchStrokes,
                    accentColor: widget.topic.primaryColor,
                  );
                },
                icon: Icon(
                  Icons.draw_rounded,
                  color: _wonderMode ? const Color(0xFFFDE047) : AppTheme.oceanMid,
                ),
                visualDensity: VisualDensity.compact,
              ),
              // BGM / SFX quick mute toggle
              IconButton(
                tooltip: SoundService.instance.enabled
                    ? 'Matikan Musik & Suara'
                    : 'Nyalakan Musik & Suara',
                onPressed: () {
                  final next = !SoundService.instance.enabled;
                  SoundService.instance.enabled = next;
                  widget.appState.updateSettings(
                    widget.appState.settings.copyWith(soundEnabled: next),
                  );
                  if (next) {
                    SoundService.instance.startBgm(
                      forceRestart: true,
                      wonderMode: _wonderMode,
                    );
                    SoundService.instance.playTap();
                  }
                  setState(() {});
                },
                icon: Icon(
                  SoundService.instance.enabled
                      ? Icons.music_note_rounded
                      : Icons.music_off_rounded,
                  color: _wonderMode ? Colors.white : AppTheme.oceanMid,
                ),
                visualDensity: VisualDensity.compact,
              ),
              // Pause Menu button
              IconButton(
                tooltip: 'Jeda (Pause)',
                onPressed: _openPauseMenu,
                icon: Icon(
                  Icons.pause_circle_outline_rounded,
                  color: _wonderMode ? Colors.white : AppTheme.inkDark,
                ),
                visualDensity: VisualDensity.compact,
              ),
              // Hint toggle button
              IconButton(
                tooltip: 'Petunjuk',
                onPressed: () {
                  if (!_showHint) {
                    _hintsUsed++;
                  }
                  setState(() => _showHint = !_showHint);
                },
                icon: Icon(
                  Icons.lightbulb_outline_rounded,
                  color: _showHint ? AppTheme.amber : AppTheme.inkMuted,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _wonderMode
                  ? const Color(0xFF581C87)
                  : widget.topic.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _wonderMode
                    ? const Color(0xFFF472B6)
                    : widget.topic.primaryColor.withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              currentQ.prompt,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: _wonderMode ? Colors.white : AppTheme.inkDark,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openVisualZoom(MathQuestion q) {
    _joystickAxis = 0;
    _heldKeys.clear();
    setState(() => _paused = true);
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.zoom_in_rounded, color: AppTheme.oceanMid),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Perbesar Gambar Soal',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.inkDark,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  q.prompt,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.inkDark,
                  ),
                ),
                const SizedBox(height: 12),
                MathVisualWidget(
                  spec: q.visual,
                  accentColor: widget.topic.primaryColor,
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.topic.primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Tutup & Lanjut Main'),
                ),
              ],
            ),
          ),
        ),
      ),
    ).then((_) {
      if (mounted) setState(() => _paused = false);
    });
  }

  Future<void> _openPauseMenu() async {
    _joystickAxis = 0;
    _heldKeys.clear();
    SoundService.instance.playTap();
    setState(() => _paused = true);

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final useJoy = widget.appState.settings.useJoystick;
          return Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Jeda Petualangan',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.inkDark,
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Control style toggle (Joystick vs Buttons)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.sports_esports_rounded,
                            color: AppTheme.oceanMid,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Kontrol Joystick',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.inkDark,
                              ),
                            ),
                          ),
                          Switch(
                            value: useJoy,
                            onChanged: (val) async {
                              await widget.appState.updateSettings(
                                widget.appState.settings.copyWith(
                                  useJoystick: val,
                                ),
                              );
                              setModalState(() {});
                              if (mounted) setState(() {});
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.of(ctx).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.emerald,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Lanjut Main'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () async {
                        Navigator.of(ctx).pop();
                        final changed = await showDialog<bool>(
                          context: context,
                          builder: (_) => CharacterProfileDialog(
                            appState: widget.appState,
                          ),
                        );
                        if (changed == true && mounted) {
                          _loadSpriteSheet();
                        }
                      },
                      icon: const Icon(Icons.person_rounded),
                      label: const Text('Ganti Karakter'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => WonderAdventureScreen(
                              appState: widget.appState,
                              topic: widget.topic,
                              stageNumber: widget.stageNumber,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text('Ulangi Level'),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.map_rounded, color: AppTheme.coral),
                      label: const Text(
                        'Kembali ke Peta Pulau',
                        style: TextStyle(
                          color: AppTheme.coral,
                          fontWeight: FontWeight.w800,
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
    );

    if (mounted) {
      setState(() => _paused = false);
    }
  }

  Widget _buildControlsBar() {
    final useJoystick = widget.appState.settings.useJoystick;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      color: _wonderMode ? const Color(0xFF1E1B4B) : const Color(0xFF78350F),
      child: Row(
        children: [
          if (useJoystick)
            _SimpleJoystick(
              accentColor: _wonderMode
                  ? const Color(0xFFC084FC)
                  : const Color(0xFF38BDF8),
              onAxisChanged: (axis) => _joystickAxis = axis,
            )
          else ...[
            _DirHoldBtn(
              icon: Icons.arrow_back_rounded,
              label: 'KIRI',
              onChanged: (down) => _joystickAxis = down ? -1.0 : 0.0,
            ),
            const SizedBox(width: 10),
            _DirHoldBtn(
              icon: Icons.arrow_forward_rounded,
              label: 'KANAN',
              onChanged: (down) => _joystickAxis = down ? 1.0 : 0.0,
            ),
          ],
          const Spacer(),
          if (_wonderMode)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFEC4899),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '✨ ${_wonderTimer.ceil()}d',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
            ),
          GestureDetector(
            onTapDown: (_) => _triggerJump(),
            onTapUp: (_) => _releaseJump(),
            onTapCancel: _releaseJump,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _wonderMode
                      ? const [Color(0xFFEC4899), Color(0xFFA855F7)]
                      : const [Color(0xFFF59E0B), Color(0xFFEA580C)],
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black38,
                    blurRadius: 6,
                    offset: Offset(0, 3),
                  ),
                ],
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.75),
                  width: 2.2,
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 22),
                  SizedBox(width: 6),
                  Text(
                    'LOMPAT',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVictoryScreen() {
    final stars = _computeStars();
    final accuracy = (_firstTryCorrect / _questions.length * 100).round();

    return Scaffold(
      backgroundColor: AppTheme.creamBg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 440),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 20,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.emoji_events_rounded,
                      size: 48,
                      color: AppTheme.amber,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Petualangan Wonder Selesai!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.inkDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${widget.topic.islandName} • Level ${widget.stageNumber}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(3, (i) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(
                          Icons.star_rounded,
                          size: 44,
                          color: i < stars
                              ? AppTheme.amber
                              : const Color(0xFFE2E8F0),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _StatPill(
                          label: 'Akurasi',
                          value: '$accuracy%',
                          color: AppTheme.emerald,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatPill(
                          label: 'Koin Bintang',
                          value: '$_coinsEarned',
                          color: AppTheme.amber,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.topic.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: const Icon(Icons.map_rounded),
                      label: const Text('Kembali ke Peta Pulau'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Simple, tactile horizontal virtual joystick for kid-friendly touch & mouse play.
class _SimpleJoystick extends StatefulWidget {
  const _SimpleJoystick({
    required this.accentColor,
    required this.onAxisChanged,
  });

  final Color accentColor;
  final ValueChanged<double> onAxisChanged;

  @override
  State<_SimpleJoystick> createState() => _SimpleJoystickState();
}

class _SimpleJoystickState extends State<_SimpleJoystick> {
  static const double _trackWidth = 148.0;
  static const double _trackHeight = 56.0;
  static const double _knobSize = 46.0;
  static const double _maxOffset = (_trackWidth - _knobSize) / 2 - 4;

  double _axis = 0.0;

  void _updateFromLocalX(double localX) {
    final center = _trackWidth / 2;
    final raw = ((localX - center) / _maxOffset).clamp(-1.0, 1.0);
    final next = raw.abs() < 0.12 ? 0.0 : raw;
    if (next != _axis) {
      setState(() => _axis = next);
      widget.onAxisChanged(next);
    }
  }

  void _reset() {
    if (_axis != 0.0) {
      setState(() => _axis = 0.0);
      widget.onAxisChanged(0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (d) => _updateFromLocalX(d.localPosition.dx),
      onPanUpdate: (d) => _updateFromLocalX(d.localPosition.dx),
      onPanEnd: (_) => _reset(),
      onPanCancel: _reset,
      onTapDown: (d) => _updateFromLocalX(d.localPosition.dx),
      onTapUp: (_) => _reset(),
      onTapCancel: _reset,
      child: Container(
        width: _trackWidth,
        height: _trackHeight,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.28),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.45),
            width: 2,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Subtle left & right directional chevrons inside track
            Positioned(
              left: 12,
              child: Icon(
                Icons.chevron_left_rounded,
                color: _axis < -0.15
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.45),
                size: 26,
              ),
            ),
            Positioned(
              right: 12,
              child: Icon(
                Icons.chevron_right_rounded,
                color: _axis > 0.15
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.45),
                size: 26,
              ),
            ),
            // Movable thumb knob
            Transform.translate(
              offset: Offset(_axis * _maxOffset, 0),
              child: Container(
                width: _knobSize,
                height: _knobSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white,
                      widget.accentColor,
                    ],
                  ),
                  border: Border.all(color: Colors.white, width: 2.5),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black38,
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.drag_indicator_rounded,
                  color: Color(0xFF0F172A),
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DirHoldBtn extends StatelessWidget {
  const _DirHoldBtn({
    required this.icon,
    required this.label,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => onChanged(true),
      onTapUp: (_) => onChanged(false),
      onTapCancel: () => onChanged(false),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF38BDF8).withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.75), width: 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
