import 'package:audioplayers/audioplayers.dart';

/// Offline cross-platform (Android, Web, Desktop) BGM & sound effects player.
/// Configures non-exclusive Android audio focus so SFX never kills BGM!
class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  static final AudioContext _mixAudioContext = AudioContext(
    android: const AudioContextAndroid(
      isSpeakerphoneOn: false,
      stayAwake: false,
      contentType: AndroidContentType.music,
      usageType: AndroidUsageType.game,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.ambient,
      options: const {AVAudioSessionOptions.mixWithOthers},
    ),
  );

  bool _enabled = true;
  bool get enabled => _enabled;
  set enabled(bool value) {
    _enabled = value;
    if (!value) {
      stopBgm();
    }
  }

  AudioPlayer? _sfxPlayer;
  AudioPlayer? _bgmPlayer;
  bool _bgmPlaying = false;
  String _currentBgmTrack = 'bgm_island.wav';

  Future<AudioPlayer> _ensureSfxPlayer() async {
    if (_sfxPlayer != null) return _sfxPlayer!;
    final p = AudioPlayer();
    try {
      await p.setAudioContext(_mixAudioContext);
      await p.setPlayerMode(PlayerMode.lowLatency);
    } catch (_) {}
    _sfxPlayer = p;
    return p;
  }

  Future<AudioPlayer> _ensureBgmPlayer() async {
    if (_bgmPlayer != null) return _bgmPlayer!;
    final p = AudioPlayer();
    try {
      await p.setAudioContext(_mixAudioContext);
      await p.setReleaseMode(ReleaseMode.loop);
    } catch (_) {}
    _bgmPlayer = p;
    return p;
  }

  Future<void> _play(String fileName, {double volume = 0.7}) async {
    if (!_enabled) return;
    try {
      final p = await _ensureSfxPlayer();
      await p.stop();
      await p.setVolume(volume);
      await p.play(AssetSource('sfx/$fileName'));
    } catch (_) {
      // Safe no-op in headless widget tests or blocked autoplay contexts.
    }
  }

  Future<void> startBgm({
    bool forceRestart = false,
    bool wonderMode = false,
  }) async {
    final targetTrack = wonderMode ? 'bgm_wonder.wav' : 'bgm_island.wav';
    if (!_enabled) {
      _currentBgmTrack = targetTrack;
      return;
    }
    if (_bgmPlaying && !forceRestart && _currentBgmTrack == targetTrack) return;
    _currentBgmTrack = targetTrack;
    try {
      final p = await _ensureBgmPlayer();
      await p.stop();
      await p.setReleaseMode(ReleaseMode.loop);
      await p.setVolume(wonderMode ? 0.28 : 0.22);
      await p.play(AssetSource('sfx/$targetTrack'));
      _bgmPlaying = true;
    } catch (_) {
      _bgmPlaying = false;
    }
  }

  Future<void> setWonderBgm(bool wonderMode) =>
      startBgm(wonderMode: wonderMode);

  Future<void> stopBgm() async {
    _bgmPlaying = false;
    try {
      await _bgmPlayer?.stop();
    } catch (_) {}
  }

  Future<void> playTap() => _play('tap.wav', volume: 0.55);
  Future<void> playJump() => _play('jump.wav', volume: 0.65);
  Future<void> playCoin() => _play('coin.wav', volume: 0.60);
  Future<void> playBoing() => _play('boing.wav', volume: 0.72);
  Future<void> playBoost() => _play('boost.wav', volume: 0.72);
  Future<void> playWonder() => _play('wonder.wav', volume: 0.80);
  Future<void> playHurt() => _play('hurt.wav', volume: 0.65);
  Future<void> playCorrect() => _play('correct.wav', volume: 0.75);
  Future<void> playWrong() => _play('wrong.wav', volume: 0.60);
  Future<void> playVictory() => _play('victory.wav', volume: 0.85);
}
