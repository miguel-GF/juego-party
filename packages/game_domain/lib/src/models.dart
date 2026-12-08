import 'dart:collection';

enum MatchStatus { lobby, running, completed, aborted }

class GameEvent {
  const GameEvent(this.type, {this.data = const <String, Object?>{}});

  final String type;
  final Map<String, Object?> data;
}

class PlayerSnapshot {
  PlayerSnapshot({
    required this.id,
    required this.displayName,
    required this.isBot,
    required this.position,
    required this.tickets,
    required List<String> visitedAttractionIds,
    required List<String> completedDistricts,
    required this.memoryPoints,
    required this.minigamePlacementPoints,
  }) : visitedAttractionIds = UnmodifiableListView(visitedAttractionIds),
       completedDistricts = UnmodifiableListView(completedDistricts);

  final String id;
  final String displayName;
  final bool isBot;
  final int position;
  final int tickets;
  final UnmodifiableListView<String> visitedAttractionIds;
  final UnmodifiableListView<String> completedDistricts;
  final int memoryPoints;
  final int minigamePlacementPoints;

  int get totalScore => memoryPoints + minigamePlacementPoints;
}

class AttractionSnapshot {
  const AttractionSnapshot({
    required this.id,
    required this.districtId,
    required this.name,
    this.firstVisitorPlayerId,
  });

  final String id;
  final String districtId;
  final String name;
  final String? firstVisitorPlayerId;
}

class PlayerStanding {
  const PlayerStanding({
    required this.playerId,
    required this.rank,
    required this.totalScore,
    required this.memoryPoints,
    required this.minigamePlacementPoints,
    required this.tickets,
  });

  final String playerId;
  final int rank;
  final int totalScore;
  final int memoryPoints;
  final int minigamePlacementPoints;
  final int tickets;
}

class MatchResult {
  MatchResult(List<PlayerStanding> standings)
    : standings = UnmodifiableListView(standings);

  final UnmodifiableListView<PlayerStanding> standings;

  PlayerStanding get winner => standings.first;
}

class MatchSnapshot {
  MatchSnapshot({
    required this.matchId,
    required this.status,
    required this.roundNumber,
    required this.turnNumber,
    required this.activePlayerId,
    required List<PlayerSnapshot> players,
    required List<AttractionSnapshot> attractions,
    required List<GameEvent> eventHistory,
    this.result,
  }) : players = UnmodifiableListView(players),
       attractions = UnmodifiableListView(attractions),
       eventHistory = UnmodifiableListView(eventHistory);

  final String matchId;
  final MatchStatus status;
  final int roundNumber;
  final int turnNumber;
  final String? activePlayerId;
  final UnmodifiableListView<PlayerSnapshot> players;
  final UnmodifiableListView<AttractionSnapshot> attractions;
  final UnmodifiableListView<GameEvent> eventHistory;
  final MatchResult? result;

  Map<String, AttractionSnapshot> get attractionsById =>
      <String, AttractionSnapshot>{
        for (final attraction in attractions) attraction.id: attraction,
      };

  PlayerSnapshot player(String id) =>
      players.firstWhere((player) => player.id == id);
}
