import 'dart:math';

import 'package:flutter/material.dart';

import 'travel_game_models.dart';

enum MinigameId { coinHunt, perfectBrake, flashMemory }

class MinigameDefinition {
  const MinigameDefinition({
    required this.id,
    required this.protocolId,
    required this.title,
    required this.instructions,
    required this.durationSeconds,
    required this.icon,
    required this.accent,
    this.supportedModes = TravelRoundMode.values,
  });

  final MinigameId id;
  final String protocolId;
  final String title;
  final String instructions;
  final int durationSeconds;
  final IconData icon;
  final Color accent;
  final List<TravelRoundMode> supportedModes;
}

const Map<MinigameId, MinigameDefinition> minigameDefinitions =
    <MinigameId, MinigameDefinition>{
      MinigameId.coinHunt: MinigameDefinition(
        id: MinigameId.coinHunt,
        protocolId: 'MG-01',
        title: 'Caza Monedas',
        instructions: 'Toca las doradas y evita los objetivos rojos.',
        durationSeconds: 20,
        icon: Icons.monetization_on_rounded,
        accent: Color(0xFFFFD166),
        supportedModes: <TravelRoundMode>[
          TravelRoundMode.freeForAll,
          TravelRoundMode.twoVsTwo,
          TravelRoundMode.threeVsOne,
        ],
      ),
      MinigameId.perfectBrake: MinigameDefinition(
        id: MinigameId.perfectBrake,
        protocolId: 'MG-03',
        title: 'Freno Perfecto',
        instructions: 'Deten el indicador lo mas cerca posible del centro.',
        durationSeconds: 20,
        icon: Icons.speed_rounded,
        accent: Color(0xFF54E1FF),
        supportedModes: <TravelRoundMode>[
          TravelRoundMode.freeForAll,
          TravelRoundMode.twoVsTwo,
          TravelRoundMode.threeVsOne,
        ],
      ),
      MinigameId.flashMemory: MinigameDefinition(
        id: MinigameId.flashMemory,
        protocolId: 'MG-02',
        title: 'Memoria Relampago',
        instructions: 'Observa la secuencia y repitela en el mismo orden.',
        durationSeconds: 25,
        icon: Icons.grid_view_rounded,
        accent: Color(0xFFB98CFF),
        supportedModes: <TravelRoundMode>[
          TravelRoundMode.freeForAll,
          TravelRoundMode.twoVsTwo,
          TravelRoundMode.threeVsOne,
        ],
      ),
    };

List<MinigameId> seededMinigameOrder(int seed) {
  final order = MinigameId.values.toList();
  order.shuffle(Random(seed));
  return order;
}

MinigameId minigameForRound(List<MinigameId> order, int round) {
  if (order.isEmpty || round < 1) {
    throw ArgumentError('Se necesita una ronda positiva y un orden no vacio.');
  }
  return order[(round - 1) % order.length];
}

int normalizeMinigameScore(MinigameId id, int rawScore) {
  final score = switch (id) {
    MinigameId.coinHunt => rawScore * 5,
    MinigameId.perfectBrake || MinigameId.flashMemory => rawScore,
  };
  return score.clamp(0, 100);
}

class MinigameInputEvent {
  const MinigameInputEvent({
    required this.elapsedMilliseconds,
    required this.action,
    required this.value,
  });

  final int elapsedMilliseconds;
  final String action;
  final double value;
}

class MinigameStanding {
  const MinigameStanding({
    required this.playerId,
    required this.score,
    required this.rank,
    required this.prize,
  });

  final String playerId;
  final int score;
  final int rank;
  final int prize;
}

enum MinigameCue { success, miss, perfect }
