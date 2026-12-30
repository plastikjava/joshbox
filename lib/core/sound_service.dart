import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'app_state.dart';

class SoundService {
  static const List<String> _files = [
    'tap.wav',
    'swap.wav',
    'invalid.wav',
    'pop_1.wav',
    'pop_2.wav',
    'pop_3.wav',
    'pop_4.wav',
    'pop_5.wav',
    'pop_6.wav',
    'special.wav',
    'explosion.wav',
    'paddle.wav',
    'brick_1.wav',
    'brick_2.wav',
    'brick_3.wav',
    'brick_4.wav',
    'brick_5.wav',
    'brick_metal.wav',
    'powerup.wav',
    'laser.wav',
    'shield.wav',
    'lose_ball.wav',
    'level_win.wav',
    'level_fail.wav',
    'meow_happy.wav',
    'meow_oops.wav',
  ];

  /// The same sound is not retriggered faster than this (e.g. multi-ball wall hits).
  static const int _minRepeatMs = 45;

  final AppState appState;
  final Map<String, AudioPlayer> _players = {};
  final Map<String, int> _lastPlayedMs = {};
  final Stopwatch _clock = Stopwatch()..start();
  bool _started = false;
  bool _disposed = false;

  SoundService(this.appState);

  /// Preloads one player per sound so that playing never has to load anything.
  Future<void> init() async {
    if (_started) return;
    _started = true;
    try {
      // No audio focus: effects must neither cut each other off nor stop other apps' audio.
      await AudioPlayer.global.setAudioContext(
        AudioContext(android: const AudioContextAndroid(audioFocus: AndroidAudioFocus.none)),
      );
    } catch (_) {
      // Safe fallback in headless/test environments
    }
    await Future.wait(_files.map(_preload));
  }

  Future<void> _preload(String fileName) async {
    AudioPlayer? player;
    try {
      player = AudioPlayer();
      // Low latency mode never reports completion, so the default position updater
      // would leak one endless per-frame callback for every single sound played.
      player.positionUpdater = null;
      await player.setPlayerMode(PlayerMode.lowLatency);
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setSource(AssetSource('sounds/$fileName'));
      if (_disposed) {
        await player.dispose();
      } else {
        _players[fileName] = player;
      }
    } catch (_) {
      // A sound that cannot be loaded simply stays silent.
    }
  }

  void _play(String fileName, {double volume = 0.85}) {
    if (!appState.soundEnabled) return;
    final player = _players[fileName];
    if (player == null) return;
    final now = _clock.elapsedMilliseconds;
    final last = _lastPlayedMs[fileName];
    if (last != null && now - last < _minRepeatMs) return;
    _lastPlayedMs[fileName] = now;
    unawaited(_restart(player, volume));
  }

  Future<void> _restart(AudioPlayer player, double volume) async {
    try {
      await player.stop(); // rewinds, required before a low latency sound can play again
      if (player.volume != volume) await player.setVolume(volume);
      await player.resume();
    } catch (_) {
      // Sound effects are never worth interrupting the game for.
    }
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

  /// Plays a sound that the game made itself, [wav] is only asked for once.
  /// These need the normal player mode, the fast one can only read files.
  void playMade(String id, Uint8List Function() wav, {double volume = 0.8}) {
    if (!appState.soundEnabled || !_started || _disposed) return;
    unawaited(_playMade(id, wav, volume));
  }

  Future<void> _playMade(String id, Uint8List Function() wav, double volume) async {
    try {
      var player = _players[id];
      if (player == null) {
        player = _players[id] = AudioPlayer();
        player.positionUpdater = null;
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setVolume(volume);
        await player.setSourceBytes(wav(), mimeType: 'audio/wav');
      } else {
        await player.stop();
      }
      if (!_disposed) await player.resume();
    } catch (_) {
      // Sound effects are never worth interrupting the game for.
    }
  }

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
    _disposed = true;
    for (final p in _players.values) {
      p.dispose();
    }
    _players.clear();
  }
}
