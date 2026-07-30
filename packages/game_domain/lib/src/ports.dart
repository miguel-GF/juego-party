import 'dart:collection';

import 'models.dart' as model;

abstract interface class RandomSource {
  int nextInt(int max);
}

abstract interface class MatchSimulator {
  model.MatchSnapshot get snapshot;

  model.MatchSnapshot runToCompletion();
}

abstract interface class MatchSimulatorFactory {
  MatchSimulator create({required String matchId, required int seed});
}

enum PropertyDecision { buy, decline }

enum MarketDecision { coins, protection }

class PlayerView {
  PlayerView({
    required this.playerId,
    required this.cash,
    required this.netWorth,
    required this.isLeader,
    required List<String> propertyIds,
    required List<String> completedDistricts,
  }) : propertyIds = UnmodifiableListView(propertyIds),
       completedDistricts = UnmodifiableListView(completedDistricts);

  final String playerId;
  final int cash;
  final int netWorth;
  final bool isLeader;
  final UnmodifiableListView<String> propertyIds;
  final UnmodifiableListView<String> completedDistricts;
}

class PropertyOffer {
  const PropertyOffer({
    required this.player,
    required this.propertyId,
    required this.price,
    required this.canAfford,
    required this.completesDistrict,
  });

  final PlayerView player;
  final String propertyId;
  final int price;
  final bool canAfford;
  final bool completesDistrict;
}

class MarketOffer {
  const MarketOffer({required this.player});

  final PlayerView player;
}

class SabotageTarget {
  const SabotageTarget({
    required this.playerId,
    required this.cash,
    required this.netWorth,
  });

  final String playerId;
  final int cash;
  final int netWorth;
}

class SabotageOffer {
  SabotageOffer({required this.actor, required List<SabotageTarget> targets})
    : targets = UnmodifiableListView(targets);

  final PlayerView actor;
  final UnmodifiableListView<SabotageTarget> targets;
}

class MinigameContext {
  const MinigameContext({required this.player, required this.minigameId});

  final PlayerView player;
  final String minigameId;
}

/// Punto de extensión para bots, jugador humano, replay o un agente remoto.
/// El motor de reglas sólo conoce decisiones, nunca widgets ni sockets.
abstract interface class PlayerStrategy {
  PropertyDecision chooseProperty(PropertyOffer offer);

  MarketDecision chooseMarket(MarketOffer offer);

  String? chooseSabotageTarget(SabotageOffer offer);

  int minigameScore(MinigameContext context);
}
