import 'package:casilla_caos_domain/game_domain.dart';

import 'seeded_random.dart';

/// Política de bot determinista y reemplazable.
///
/// No conoce el tablero ni modifica el estado: sólo responde a ofertas que le
/// entrega el motor. Esto permite sustituirla por una política humana, replay
/// o servicio remoto sin tocar las reglas económicas.
class BalancedBotStrategy implements PlayerStrategy {
  BalancedBotStrategy(this._random);

  final SeededRandom _random;

  @override
  PropertyDecision chooseProperty(PropertyOffer offer) {
    if (!offer.canAfford) return PropertyDecision.decline;
    if (offer.completesDistrict) return PropertyDecision.buy;
    return offer.player.cash - offer.price >= 15
        ? PropertyDecision.buy
        : PropertyDecision.decline;
  }

  @override
  MarketDecision chooseMarket(MarketOffer offer) {
    return offer.player.isLeader
        ? MarketDecision.protection
        : MarketDecision.coins;
  }

  @override
  String? chooseSabotageTarget(SabotageOffer offer) {
    if (offer.targets.isEmpty) return null;
    final ordered = [...offer.targets]
      ..sort((a, b) {
        final netWorthOrder = b.netWorth.compareTo(a.netWorth);
        return netWorthOrder == 0
            ? a.playerId.compareTo(b.playerId)
            : netWorthOrder;
      });
    return ordered.first.playerId;
  }

  @override
  int minigameScore(MinigameContext context) {
    // Una distribución reproducible evita que el simulador sea perfecto.
    return 40 + _random.nextInt(61);
  }
}
