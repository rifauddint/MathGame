import 'package:audioplayers/audioplayers.dart';

/// Offline cross-platform (Android, Web, Desktop) sound effects player.
/// Gracefully ignores audio errors in headless test environments.
class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  bool enabled = true;
  AudioPlayer? _player;

  Future<void> _play(String fileName, {double volume = 0.7}) async {
    if (!enabled) return;
    try {
      _player ??= AudioPlayer();
      await _player!.stop();
      await _player!.setVolume(volume);
      await _player!.play(AssetSource('sfx/$fileName'));
    } catch (_) {
      // Safe no-op in headless widget tests or blocked autoplay contexts.
    }
  }

  Future<void> playTap() => _play('tap.wav', volume: 0.55);
  Future<void> playJump() => _play('jump.wav', volume: 0.65);
  Future<void> playCorrect() => _play('correct.wav', volume: 0.75);
  Future<void> playWrong() => _play('wrong.wav', volume: 0.60);
  Future<void> playVictory() => _play('victory.wav', volume: 0.85);
}
