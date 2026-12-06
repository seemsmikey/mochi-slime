import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Tiny procedural sound cues made specially for Mochi.
class AudioService {
  AudioService._();

  static final AudioService instance = AudioService._();

  final List<AudioPlayer> _pool = [];
  AudioPlayer? _music;
  int _next = 0;
  bool soundOn = true;
  bool musicOn = true;
  bool _musicPlaying = false;
  bool _ready = false;

  Future<void> init() async {
    for (var i = 0; i < 4; i++) {
      final player = AudioPlayer(playerId: 'mochi_sfx_$i');
      try {
        await player.setPlayerMode(PlayerMode.lowLatency);
        await player.setReleaseMode(ReleaseMode.stop);
      } catch (_) {
        // Platform may not support low latency; normal playback is okay.
      }
      _pool.add(player);
    }
    _ready = true;
  }

  Future<void> play(String name, {double volume = 0.72}) async {
    if (!soundOn || !_ready) return;
    try {
      final player = _pool[_next % _pool.length];
      _next++;
      await player.stop();
      await player.play(AssetSource('audio/$name.wav'), volume: volume);
    } catch (error) {
      debugPrint('Mochi sound failed: $error');
    }
  }

  Future<void> startMusic() async {
    if (!musicOn || _musicPlaying) return;
    try {
      _music ??= AudioPlayer(playerId: 'mochi_music');
      await _music!.setReleaseMode(ReleaseMode.loop);
      await _music!.play(AssetSource('audio/cozy_loop.wav'), volume: 0.22);
      _musicPlaying = true;
    } catch (error) {
      debugPrint('Mochi music failed: $error');
    }
  }

  Future<void> stopMusic() async {
    if (!_musicPlaying) return;
    try {
      await _music?.stop();
    } catch (_) {}
    _musicPlaying = false;
  }

  Future<void> setMusicEnabled(bool enabled) async {
    musicOn = enabled;
    if (enabled) {
      await startMusic();
    } else {
      await stopMusic();
    }
  }

  Future<void> pauseForLifecycle() async {
    if (_musicPlaying) {
      try {
        await _music?.pause();
      } catch (_) {}
      _musicPlaying = false;
    }
  }

  Future<void> resumeForLifecycle() async {
    if (musicOn) {
      _musicPlaying = false;
      await startMusic();
    }
  }

  Future<void> dispose() async {
    for (final player in _pool) {
      await player.dispose();
    }
    await _music?.dispose();
  }
}

class Haptics {
  Haptics._();

  static bool enabled = true;

  static Future<void> tap(String strength) async {
    if (!enabled) return;
    try {
      switch (strength) {
        case 'light':
          await HapticFeedback.lightImpact();
          break;
        case 'medium':
          await HapticFeedback.mediumImpact();
          break;
        case 'heavy':
          await HapticFeedback.heavyImpact();
          break;
        case 'vibrate':
          await HapticFeedback.vibrate();
          break;
        default:
          break;
      }
    } catch (_) {
      // Desktop platforms simply do not have haptics.
    }
  }
}
