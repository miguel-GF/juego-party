import 'package:casilla_caos_domain/game_domain.dart';

import 'seeded_random.dart';

/// PolÃ­tica de bot determinista y reemplazable para la experiencia turÃ­stica.
class BalancedBotStrategy implements PlayerStrategy {
  BalancedBotStrategy(this._random);

  final SeededRandom _random;

  @override
  bool useShortcut(RouteOffer offer) {
    // Guarda boletos para eventos y usa el atajo cuando estÃ¡ lejos del lÃ­der.
    return offer.player.tickets >= offer.cost && !offer.player.isLeader;
  }

  @override
  String? chooseEventTarget(EventOffer offer) {
    if (offer.targets.isEmpty) return null;
    final ordered = [...offer.targets]
      ..sort((a, b) {
        final scoreOrder = b.totalScore.compareTo(a.totalScore);
        return scoreOrder == 0 ? a.playerId.compareTo(b.playerId) : scoreOrder;
      });
    return ordered.first.playerId;
  }

  @override
  int minigameScore(MinigameContext context) {
    // Una distribuciÃ³n reproducible evita que el simulador sea perfecto.
    return 40 + _random.nextInt(61);
  }
}
