import 'dart:convert';

import 'package:casilla_caos/src/presentation/game_audio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('los efectos provisionales son archivos WAV PCM válidos', () {
    for (final sound in GameSound.values) {
      final bytes = ProceduralAudioLibrary.effect(sound);
      expect(ascii.decode(bytes.sublist(0, 4)), 'RIFF');
      expect(ascii.decode(bytes.sublist(8, 12)), 'WAVE');
      expect(bytes.length, greaterThan(1000));
    }
  });

  test('la música procedural tiene duración suficiente para un loop', () {
    final music = ProceduralAudioLibrary.musicLoop();

    expect(ascii.decode(music.sublist(0, 4)), 'RIFF');
    expect(music.length, greaterThan(ProceduralAudioLibrary.sampleRate * 10));
    expect(identical(music, ProceduralAudioLibrary.musicLoop()), isTrue);
  });
}
