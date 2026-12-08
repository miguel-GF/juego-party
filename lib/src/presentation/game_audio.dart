import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

enum GameSound {
  roll,
  step,
  travelDeparture,
  destinationReveal,
  minigameStart,
  postcardShutter,
  nextStop,
  crowdApplause,
  albumComplete,
  coin,
  pay,
  buy,
  sabotage,
  shield,
  event,
  countdown,
  success,
  miss,
  perfect,
  minigameFinish,
}

/// Temporary procedural soundtrack and effects.
///
/// Every clip is generated as PCM WAV in memory, so the prototype has no
/// licensed audio dependency. Production assets can replace this controller
/// without changing the match flow that triggers each cue.
class GameAudioController {
  GameAudioController({this.platformPlaybackEnabled = true});

  final bool platformPlaybackEnabled;
  AudioPlayer? _music;
  List<AudioPlayer>? _effects;
  final Map<GameSound, Uint8List> _clips = <GameSound, Uint8List>{
    for (final sound in GameSound.values)
      sound: ProceduralAudioLibrary.effect(sound),
  };
  int _effectCursor = 0;
  bool _enabled = true;
  bool _initialized = false;
  bool _appActive = true;

  bool get enabled => _enabled;

  void _ensurePlayers() {
    if (_music != null || !platformPlaybackEnabled) return;
    _music = AudioPlayer(playerId: 'casilla-caos-music');
    _effects = List<AudioPlayer>.generate(
      4,
      (index) => AudioPlayer(playerId: 'casilla-caos-fx-$index'),
    );
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    if (!_enabled || !_appActive || !platformPlaybackEnabled) return;
    _ensurePlayers();
    try {
      await _music!.setReleaseMode(ReleaseMode.loop);
      await _music!.play(
        BytesSource(ProceduralAudioLibrary.musicLoop(), mimeType: 'audio/wav'),
        volume: .12,
      );
    } catch (_) {
      // Audio plugins are not registered in widget tests and can be absent on
      // unsupported development hosts. Visual feedback must keep working.
    }
  }

  void play(GameSound sound, {double volume = .55}) {
    final effects = _effects;
    if (!_enabled || !_appActive || effects == null) return;
    final player = effects[_effectCursor++ % effects.length];
    unawaited(_playEffect(player, _clips[sound]!, volume));
  }

  Future<void> _playEffect(
    AudioPlayer player,
    Uint8List bytes,
    double volume,
  ) async {
    try {
      await player.play(
        BytesSource(bytes, mimeType: 'audio/wav'),
        volume: volume,
        mode: PlayerMode.lowLatency,
      );
    } catch (_) {
      // See initialize(): audio is an enhancement, never a match blocker.
    }
  }

  Future<void> setEnabled(bool value) async {
    _enabled = value;
    final music = _music;
    final effects = _effects;
    if (!platformPlaybackEnabled) return;
    try {
      if (!value) {
        await music?.pause();
        for (final player in effects ?? const <AudioPlayer>[]) {
          await player.stop();
        }
      } else if (_appActive) {
        if (music?.state == PlayerState.paused) {
          await music?.resume();
        } else {
          _initialized = false;
          await initialize();
        }
      }
    } catch (_) {}
  }

  Future<void> setAppActive(bool value) async {
    _appActive = value;
    final music = _music;
    if (!_enabled || music == null) return;
    try {
      if (value) {
        await music.resume();
      } else {
        await music.pause();
      }
    } catch (_) {}
  }

  Future<void> dispose() async {
    final music = _music;
    final effects = _effects;
    try {
      await music?.dispose();
      for (final player in effects ?? const <AudioPlayer>[]) {
        await player.dispose();
      }
    } catch (_) {}
  }
}

class ProceduralAudioLibrary {
  const ProceduralAudioLibrary._();

  static const int sampleRate = 22050;
  static Uint8List? _music;
  static final Map<GameSound, Uint8List> _effects = <GameSound, Uint8List>{};

  static Uint8List effect(GameSound sound) {
    return _effects.putIfAbsent(sound, () {
      return switch (sound) {
        GameSound.roll => _render(.42, (time, random) {
          final envelope = math.pow(1 - time / .42, 1.5).toDouble();
          final rattle = random.nextDouble() * 2 - 1;
          return (rattle * .38 + math.sin(time * 80) * .16) * envelope;
        }, seed: 41),
        GameSound.step => _render(.09, (time, _) {
          final envelope = math.exp(-time * 35);
          return math.sin(time * math.pi * 2 * 145) * envelope * .7;
        }),
        GameSound.travelDeparture => _render(.7, (time, _) {
          final notes = <double>[261.63, 329.63, 392.0, 523.25];
          var sample = 0.0;
          for (var index = 0; index < notes.length; index++) {
            final start = index * .11;
            if (time >= start) {
              sample +=
                  math.sin((time - start) * math.pi * 2 * notes[index]) *
                  math.exp(-(time - start) * 4.8);
            }
          }
          return sample * .2;
        }),
        GameSound.destinationReveal => _render(.72, (time, _) {
          final sweep = 420 + time * 900;
          return (math.sin(time * math.pi * 2 * sweep) * .45 +
                  math.sin(time * math.pi * 2 * sweep * 1.5) * .2) *
              math.sin(math.pi * time / .72);
        }),
        GameSound.minigameStart => _render(.5, (time, _) {
          const notes = <double>[392, 523.25, 659.25];
          var sample = 0.0;
          for (var index = 0; index < notes.length; index++) {
            final start = index * .1;
            if (time >= start) {
              sample +=
                  math.sin((time - start) * math.pi * 2 * notes[index]) *
                  math.exp(-(time - start) * 7);
            }
          }
          return sample * .25;
        }),
        GameSound.postcardShutter => _render(.34, (time, _) {
          final click =
              math.sin(time * math.pi * 2 * 1700) * math.exp(-time * 28);
          final sparkle =
              math.sin(time * math.pi * 2 * 1240) * math.exp(-time * 10);
          return click * .6 + sparkle * .22;
        }),
        GameSound.nextStop => _render(.5, (time, _) {
          final frequency = time < .24 ? 392.0 : 587.33;
          return math.sin(time * math.pi * 2 * frequency) *
              math.exp(-time * 5) *
              .35;
        }),
        GameSound.crowdApplause => _render(.62, (time, random) {
          final noise = random.nextDouble() * 2 - 1;
          return noise * math.exp(-time * 3.2) * .16 +
              math.sin(time * math.pi * 2 * 740) * math.exp(-time * 8) * .12;
        }, seed: 77),
        GameSound.albumComplete => _render(.95, (time, _) {
          const notes = <double>[392, 493.88, 587.33, 783.99];
          var sample = 0.0;
          for (var index = 0; index < notes.length; index++) {
            final start = index * .13;
            if (time >= start) {
              sample +=
                  math.sin((time - start) * math.pi * 2 * notes[index]) *
                  math.exp(-(time - start) * 3.8);
            }
          }
          return sample * .23;
        }),
        GameSound.coin => _render(.32, (time, _) {
          final envelope = math.exp(-time * 7);
          final first = math.sin(time * math.pi * 2 * 880);
          final second = math.sin(time * math.pi * 2 * 1320) * .55;
          return (first + second) * envelope * .42;
        }),
        GameSound.pay => _render(.36, (time, _) {
          final frequency = 520 - time * 650;
          return math.sin(time * math.pi * 2 * frequency) *
              math.exp(-time * 6) *
              .58;
        }),
        GameSound.buy => _render(.52, (time, _) {
          const notes = <double>[523.25, 659.25, 783.99];
          var sample = 0.0;
          for (var index = 0; index < notes.length; index++) {
            final start = index * .09;
            if (time >= start) {
              sample +=
                  math.sin((time - start) * math.pi * 2 * notes[index]) *
                  math.exp(-(time - start) * 5);
            }
          }
          return sample * .27;
        }),
        GameSound.sabotage => _render(.48, (time, random) {
          final sweep = 180 + time * 900;
          final grit = random.nextDouble() * 2 - 1;
          return (math.sin(time * math.pi * 2 * sweep) * .52 + grit * .18) *
              math.pow(1 - time / .48, .8);
        }, seed: 97),
        GameSound.shield => _render(.56, (time, _) {
          final sweep = 440 + time * 1200;
          return (math.sin(time * math.pi * 2 * sweep) +
                  math.sin(time * math.pi * 2 * sweep * 1.5) * .35) *
              math.sin(math.pi * time / .56) *
              .38;
        }),
        GameSound.event => _render(.44, (time, _) {
          final pulse = (time * 8).floor();
          final local = time * 8 - pulse;
          final frequency = pulse.isEven ? 330.0 : 494.0;
          return math.sin(local * math.pi * 2 * frequency / 8) *
              math.exp(-local * 4) *
              .5;
        }),
        GameSound.countdown => _render(.18, (time, _) {
          return math.sin(time * math.pi * 2 * 660) *
              math.exp(-time * 18) *
              .55;
        }),
        GameSound.success => _render(.26, (time, _) {
          final second = time > .08
              ? math.sin((time - .08) * math.pi * 2 * 1046.5) *
                    math.exp(-(time - .08) * 12)
              : 0.0;
          return (math.sin(time * math.pi * 2 * 784) * math.exp(-time * 11) +
                  second) *
              .42;
        }),
        GameSound.miss => _render(.3, (time, _) {
          final frequency = 210 - time * 250;
          return math.sin(time * math.pi * 2 * frequency) *
              math.exp(-time * 8) *
              .48;
        }),
        GameSound.perfect => _render(.55, (time, _) {
          const notes = <double>[659.25, 783.99, 1046.5, 1318.5];
          var sample = 0.0;
          for (var index = 0; index < notes.length; index++) {
            final start = index * .075;
            if (time >= start) {
              sample +=
                  math.sin((time - start) * math.pi * 2 * notes[index]) *
                  math.exp(-(time - start) * 7);
            }
          }
          return sample * .22;
        }),
        GameSound.minigameFinish => _render(.78, (time, _) {
          const notes = <double>[392, 523.25, 659.25, 783.99];
          var sample = 0.0;
          for (var index = 0; index < notes.length; index++) {
            final start = index * .12;
            if (time >= start) {
              sample +=
                  math.sin((time - start) * math.pi * 2 * notes[index]) *
                  math.exp(-(time - start) * 4.5);
            }
          }
          return sample * .25;
        }),
      };
    });
  }

  static Uint8List musicLoop() {
    return _music ??= _render(8, (time, random) {
      const scale = <double>[261.63, 329.63, 392.00, 493.88, 392.00, 329.63];
      final beat = (time * 4).floor();
      final localBeat = time * 4 - beat;
      final note = scale[beat % scale.length];
      final lead =
          math.sin(time * math.pi * 2 * note) *
          math.exp(-localBeat * 3.5) *
          .18;
      final bassNote = beat % 8 < 4 ? 130.81 : 146.83;
      final bass = math.sin(time * math.pi * 2 * bassNote) * .11;
      final kickPhase = time * 2 - (time * 2).floor();
      final kick =
          math.sin(kickPhase * math.pi * 2 * 58) *
          math.exp(-kickPhase * 12) *
          .24;
      final hatPhase = time * 8 - (time * 8).floor();
      final hat =
          (random.nextDouble() * 2 - 1) * math.exp(-hatPhase * 28) * .035;
      return lead + bass + kick + hat;
    }, seed: 2026);
  }

  static Uint8List _render(
    double seconds,
    double Function(double time, math.Random random) sample, {
    int seed = 1,
  }) {
    final sampleCount = (seconds * sampleRate).round();
    final bytes = Uint8List(44 + sampleCount * 2);
    final data = ByteData.sublistView(bytes);
    _ascii(bytes, 0, 'RIFF');
    data.setUint32(4, 36 + sampleCount * 2, Endian.little);
    _ascii(bytes, 8, 'WAVE');
    _ascii(bytes, 12, 'fmt ');
    data.setUint32(16, 16, Endian.little);
    data.setUint16(20, 1, Endian.little);
    data.setUint16(22, 1, Endian.little);
    data.setUint32(24, sampleRate, Endian.little);
    data.setUint32(28, sampleRate * 2, Endian.little);
    data.setUint16(32, 2, Endian.little);
    data.setUint16(34, 16, Endian.little);
    _ascii(bytes, 36, 'data');
    data.setUint32(40, sampleCount * 2, Endian.little);
    final random = math.Random(seed);
    for (var index = 0; index < sampleCount; index++) {
      final value = sample(index / sampleRate, random).clamp(-1.0, 1.0);
      data.setInt16(44 + index * 2, (value * 32767).round(), Endian.little);
    }
    return bytes;
  }

  static void _ascii(Uint8List bytes, int offset, String value) {
    for (var index = 0; index < value.length; index++) {
      bytes[offset + index] = value.codeUnitAt(index);
    }
  }
}
