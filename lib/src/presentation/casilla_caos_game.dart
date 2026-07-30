import 'package:casilla_caos_domain/game_domain.dart';
import 'package:flame/game.dart';

/// Adaptador visual mínimo. El tablero real se incorporará sin cambiar el
/// contrato ni el estado del paquete `casilla_caos_core`.
class CasillaCaosGame extends FlameGame {
  CasillaCaosGame({required MatchSimulatorFactory simulatorFactory})
    : _simulatorFactory = simulatorFactory;

  final MatchSimulatorFactory _simulatorFactory;
  MatchSnapshot? lastPractice;

  MatchSnapshot runPractice({required int seed}) {
    final simulator = _simulatorFactory.create(
      matchId: 'practice-$seed',
      seed: seed,
    );
    lastPractice = simulator.runToCompletion();
    return lastPractice!;
  }
}
