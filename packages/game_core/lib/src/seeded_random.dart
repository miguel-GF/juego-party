import 'package:casilla_caos_domain/game_domain.dart';

/// RNG pequeño y reproducible entre cliente, servidor y simulador.
///
/// No se usa para seguridad ni para aleatoriedad criptográfica. Su propósito
/// es que una semilla produzca la misma partida en pruebas y replays.
class SeededRandom implements RandomSource {
  SeededRandom(int seed) : _state = seed == 0 ? 0x6D2B79F5 : seed;

  int _state;

  @override
  int nextInt(int max) {
    if (max <= 0) {
      throw ArgumentError.value(max, 'max', 'Debe ser mayor que cero.');
    }

    var value = _state;
    value ^= value << 13;
    value ^= value >> 17;
    value ^= value << 5;
    _state = value & 0x7FFFFFFF;
    return _state % max;
  }
}
