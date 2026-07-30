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
    required this.cash,
    required List<String> propertyIds,
    required List<String> completedDistricts,
    required this.minigamePlacementPoints,
  }) : propertyIds = UnmodifiableListView(propertyIds),
       completedDistricts = UnmodifiableListView(completedDistricts);

  final String id;
  final String displayName;
  final bool isBot;
  final int position;
  final int cash;
  final UnmodifiableListView<String> propertyIds;
  final UnmodifiableListView<String> completedDistricts;
  final int minigamePlacementPoints;

  int netWorth(Map<String, PropertySnapshot> properties) {
    final propertyValue = propertyIds.fold<int>(
      0,
      (sum, id) => sum + (properties[id]?.purchasePrice ?? 0),
    );
    return cash + propertyValue + (completedDistricts.length * 10);
  }
}

class PropertySnapshot {
  const PropertySnapshot({
    required this.id,
    required this.districtId,
    required this.price,
    required this.baseRent,
    this.ownerPlayerId,
    required this.acquiredTurn,
  });

  final String id;
  final String districtId;
  final int price;
  final int baseRent;
  final String? ownerPlayerId;
  final int? acquiredTurn;

  int get purchasePrice => price;
}

class PlayerStanding {
  const PlayerStanding({
    required this.playerId,
    required this.rank,
    required this.netWorth,
    required this.cash,
    required this.minigamePlacementPoints,
  });

  final String playerId;
  final int rank;
  final int netWorth;
  final int cash;
  final int minigamePlacementPoints;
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
    required List<PropertySnapshot> properties,
    required List<GameEvent> eventHistory,
    this.result,
  }) : players = UnmodifiableListView(players),
       properties = UnmodifiableListView(properties),
       eventHistory = UnmodifiableListView(eventHistory);

  final String matchId;
  final MatchStatus status;
  final int roundNumber;
  final int turnNumber;
  final String? activePlayerId;
  final UnmodifiableListView<PlayerSnapshot> players;
  final UnmodifiableListView<PropertySnapshot> properties;
  final UnmodifiableListView<GameEvent> eventHistory;
  final MatchResult? result;

  Map<String, PropertySnapshot> get propertiesById =>
      <String, PropertySnapshot>{
        for (final property in properties) property.id: property,
      };

  PlayerSnapshot player(String id) =>
      players.firstWhere((player) => player.id == id);

  int netWorthOf(PlayerSnapshot player) => player.netWorth(propertiesById);
}
