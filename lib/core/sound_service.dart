import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'app_state.dart';

class SoundService {
  final AppState appState;
  final List<AudioPlayer> _pool = [];
  int _nextIdx = 0;
  bool _ready = false;

  SoundService(this.appState);

  Future<void> init() async {
    if (_ready) return;
    _ready = true;
    try {
      for (var i = 0; i < 6; i++) {
        final p = AudioPlayer();
        await p.setPlayerMode(PlayerMode.lowLatency);
        await p.setReleaseMode(ReleaseMode.stop);
        _pool.add(p);
      }
    } catch (_) {
      // Safe fallback in headless/test environments
    }
  }

  void _play(String fileName, {double volume = 0.85}) {
    if (!appState.soundEnabled || _pool.isEmpty) return;
    final player = _pool[_nextIdx % _pool.length];
    _nextIdx++;
    player.play(AssetSource('sounds/$fileName'), volume: volume).catchError((_) {});
  }

  void playTap() => _play('tap.wav', volume: 0.55);
  void playSwap() => _play('swap.wav', volume: 0.65);
  void playInvalid() => _play('invalid.wav', volume: 0.7);

  void playPop(int combo) {
    final idx = combo.clamp(1, 6);
    _play('pop_$idx.wav', volume: 0.85);
  }

  void playSpecial() => _play('special.wav', volume: 0.9);
  void playExplosion() => _play('explosion.wav', volume: 0.92);

  void playPaddle() => _play('paddle.wav', volume: 0.72);

  void playBrick(int combo) {
    final idx = combo.clamp(1, 5);
    _play('brick_$idx.wav', volume: 0.78);
  }

  void playMetal() => _play('brick_metal.wav', volume: 0.7);
  void playPowerUp() => _play('powerup.wav', volume: 0.88);
  void playLaser() => _play('laser.wav', volume: 0.5);
  void playShield() => _play('shield.wav', volume: 0.85);
  void playLoseBall() => _play('lose_ball.wav', volume: 0.82);

  void playWin() => _play('level_win.wav', volume: 0.95);
  void playFail() => _play('level_fail.wav', volume: 0.8);

  void playMeowHappy() => _play('meow_happy.wav', volume: 0.8);
  void playMeowOops() => _play('meow_oops.wav', volume: 0.72);

  void hapticLight() {
    if (appState.hapticsEnabled) HapticFeedback.selectionClick();
  }

  void hapticMedium() {
    if (appState.hapticsEnabled) HapticFeedback.lightImpact();
  }

  void hapticHeavy() {
    if (appState.hapticsEnabled) HapticFeedback.mediumImpact();
  }

  void dispose() {
    for (final p in _pool) {
      p.dispose();
    }
    _pool.clear();
  }
}
