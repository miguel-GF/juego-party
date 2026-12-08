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

class PlayerView {
  PlayerView({
    required this.playerId,
    required this.tickets,
    required this.totalScore,
    required this.memoryPoints,
    required this.isLeader,
    required List<String> visitedAttractionIds,
    required List<String> completedDistricts,
  }) : visitedAttractionIds = UnmodifiableListView(visitedAttractionIds),
       completedDistricts = UnmodifiableListView(completedDistricts);

  final String playerId;
  final int tickets;
  final int totalScore;
  final int memoryPoints;
  final bool isLeader;
  final UnmodifiableListView<String> visitedAttractionIds;
  final UnmodifiableListView<String> completedDistricts;
}

class RouteOffer {
  const RouteOffer({
    required this.player,
    required this.cost,
    required this.distance,
  });

  final PlayerView player;
  final int cost;
  final int distance;
}

class EventTarget {
  const EventTarget({
    required this.playerId,
    required this.tickets,
    required this.totalScore,
  });

  final String playerId;
  final int tickets;
  final int totalScore;
}

class EventOffer {
  EventOffer({
    required this.actor,
    required this.eventId,
    required List<EventTarget> targets,
  }) : targets = UnmodifiableListView(targets);

  final PlayerView actor;
  final String eventId;
  final UnmodifiableListView<EventTarget> targets;
}

class MinigameContext {
  const MinigameContext({required this.player, required this.minigameId});

  final PlayerView player;
  final String minigameId;
}

/// Punto de extensiÃ³n para bots, jugador humano, replay o un agente remoto.
/// El motor de reglas sÃ³lo conoce decisiones, nunca widgets ni sockets.
abstract interface class PlayerStrategy {
  bool useShortcut(RouteOffer offer);

  String? chooseEventTarget(EventOffer offer);

  int minigameScore(MinigameContext context);
}
