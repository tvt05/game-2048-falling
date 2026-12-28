import 'package:audioplayers/audioplayers.dart';

class AudioService {
  AudioPlayer? _bgmPlayer;
  AudioPlayer? _sfxPlayer;
  bool _bgmEnabled = true;
  bool _sfxEnabled = true;
  bool _bgmStarted = false;

  void updateSettings({
    required bool bgmEnabled,
    required bool sfxEnabled,
  }) {
    final bgmChanged = _bgmEnabled != bgmEnabled;
    _bgmEnabled = bgmEnabled;
    _sfxEnabled = sfxEnabled;

    if (bgmChanged) {
      if (_bgmEnabled) {
        startBgm();
      } else {
        stopBgm();
      }
    }
  }

  Future<void> startBgm() async {
    if (!_bgmEnabled) return;
    try {
      _bgmPlayer ??= AudioPlayer();
      if (_bgmStarted) {
        await _bgmPlayer!.resume();
        return;
      }
      await _bgmPlayer!.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer!.setVolume(0.28);
      await _bgmPlayer!.play(AssetSource('audio/bgm.wav'));
      _bgmStarted = true;
    } catch (_) {
      // Safe no-op in headless/test environments
    }
  }

  Future<void> pauseBgm() async {
    try {
      if (_bgmStarted && _bgmPlayer != null) {
        await _bgmPlayer!.pause();
      }
    } catch (_) {}
  }

  Future<void> resumeBgm() async {
    if (!_bgmEnabled) return;
    try {
      if (_bgmStarted && _bgmPlayer != null) {
        await _bgmPlayer!.resume();
      } else {
        await startBgm();
      }
    } catch (_) {}
  }

  Future<void> stopBgm() async {
    try {
      if (_bgmPlayer != null) {
        await _bgmPlayer!.stop();
      }
      _bgmStarted = false;
    } catch (_) {}
  }

  Future<void> playDrop() => _playSfx('audio/drop.wav', volume: 0.55);
  Future<void> playMerge() => _playSfx('audio/merge.wav', volume: 0.65);
  Future<void> playBigMerge() => _playSfx('audio/big_merge.wav', volume: 0.78);
  Future<void> playPowerUp() => _playSfx('audio/powerup.wav', volume: 0.65);
  Future<void> playGameOver() => _playSfx('audio/gameover.wav', volume: 0.70);

  Future<void> _playSfx(String assetPath, {double volume = 0.65}) async {
    if (!_sfxEnabled) return;
    try {
      _sfxPlayer ??= AudioPlayer();
      await _sfxPlayer!.stop();
      await _sfxPlayer!.play(AssetSource(assetPath), volume: volume);
    } catch (_) {}
  }

  void dispose() {
    try {
      _bgmPlayer?.dispose();
      _sfxPlayer?.dispose();
    } catch (_) {}
  }
}
