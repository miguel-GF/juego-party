import 'dart:collection';

sealed class TileDefinition {
  const TileDefinition(this.id);

  final String id;
}

final class StartTile extends TileDefinition {
  const StartTile(super.id);
}

final class AttractionTile extends TileDefinition {
  const AttractionTile(super.id, this.attractionId);

  final String attractionId;
}

final class EventTile extends TileDefinition {
  const EventTile(super.id);
}

final class TicketTile extends TileDefinition {
  const TicketTile(super.id, this.amount);

  final int amount;
}

final class PhotoTile extends TileDefinition {
  const PhotoTile(super.id, this.points);

  final int points;
}

final class FestivalTile extends TileDefinition {
  const FestivalTile(super.id);
}

final class RestTile extends TileDefinition {
  const RestTile(super.id);
}

class AttractionDefinition {
  const AttractionDefinition({
    required this.id,
    required this.districtId,
    required this.name,
  });

  final String id;
  final String districtId;
  final String name;
}

/// Valores de balance y tablero configurables, no constantes del motor.
class GameConfig {
  GameConfig({
    required this.players,
    required this.rounds,
    required this.boardSize,
    required this.initialTickets,
    required this.startBonusTickets,
    required this.maxDecisionSeconds,
    required this.shortcutCost,
    required this.shortcutDistance,
    required this.attractionVisitPoints,
    required this.districtCompletionPoints,
    required this.repeatVisitTickets,
    required this.firstVisitorTickets,
    required this.maxConflictEvents,
    required List<TileDefinition> board,
    required List<AttractionDefinition> attractions,
  }) : board = UnmodifiableListView(board),
       attractions = UnmodifiableListView(attractions);

  factory GameConfig.beta() {
    final attractions = <AttractionDefinition>[
      const AttractionDefinition(
        id: 'barrio_1',
        districtId: 'barrio',
        name: 'Mercado del Barrio',
      ),
      const AttractionDefinition(
        id: 'barrio_2',
        districtId: 'barrio',
        name: 'Plaza de Colores',
      ),
      const AttractionDefinition(
        id: 'centro_1',
        districtId: 'centro',
        name: 'Museo del Centro',
      ),
      const AttractionDefinition(
        id: 'centro_2',
        districtId: 'centro',
        name: 'Torre del Reloj',
      ),
      const AttractionDefinition(
        id: 'costa_1',
        districtId: 'costa',
        name: 'Muelle del Sol',
      ),
      const AttractionDefinition(
        id: 'costa_2',
        districtId: 'costa',
        name: 'Playa Escondida',
      ),
      const AttractionDefinition(
        id: 'premium_1',
        districtId: 'premium',
        name: 'Mirador de las Estrellas',
      ),
      const AttractionDefinition(
        id: 'premium_2',
        districtId: 'premium',
        name: 'Jardín Secreto',
      ),
    ];

    return GameConfig(
      players: 4,
      rounds: 6,
      boardSize: 16,
      initialTickets: 3,
      startBonusTickets: 1,
      maxDecisionSeconds: 8,
      shortcutCost: 2,
      shortcutDistance: 2,
      attractionVisitPoints: 2,
      districtCompletionPoints: 3,
      repeatVisitTickets: 1,
      firstVisitorTickets: 1,
      maxConflictEvents: 2,
      attractions: attractions,
      board: <TileDefinition>[
        const StartTile('start'),
        const AttractionTile('attraction_barrio_1', 'barrio_1'),
        const EventTile('event_1'),
        const AttractionTile('attraction_barrio_2', 'barrio_2'),
        const TicketTile('ticket_kiosk', 2),
        const AttractionTile('attraction_centro_1', 'centro_1'),
        const FestivalTile('festival'),
        const AttractionTile('attraction_centro_2', 'centro_2'),
        const PhotoTile('photo_spot', 1),
        const EventTile('event_2'),
        const AttractionTile('attraction_costa_1', 'costa_1'),
        const EventTile('event_3'),
        const AttractionTile('attraction_costa_2', 'costa_2'),
        const RestTile('rest'),
        const AttractionTile('attraction_premium_1', 'premium_1'),
        const AttractionTile('attraction_premium_2', 'premium_2'),
      ],
    );
  }

  final int players;
  final int rounds;
  final int boardSize;
  final int initialTickets;
  final int startBonusTickets;
  final int maxDecisionSeconds;
  final int shortcutCost;
  final int shortcutDistance;
  final int attractionVisitPoints;
  final int districtCompletionPoints;
  final int repeatVisitTickets;
  final int firstVisitorTickets;
  final int maxConflictEvents;
  final UnmodifiableListView<TileDefinition> board;
  final UnmodifiableListView<AttractionDefinition> attractions;

  GameConfig copyWith({
    int? players,
    int? rounds,
    int? initialTickets,
    int? startBonusTickets,
    int? maxDecisionSeconds,
    int? shortcutCost,
    int? shortcutDistance,
    int? maxConflictEvents,
  }) {
    return GameConfig(
      players: players ?? this.players,
      rounds: rounds ?? this.rounds,
      boardSize: boardSize,
      initialTickets: initialTickets ?? this.initialTickets,
      startBonusTickets: startBonusTickets ?? this.startBonusTickets,
      maxDecisionSeconds: maxDecisionSeconds ?? this.maxDecisionSeconds,
      shortcutCost: shortcutCost ?? this.shortcutCost,
      shortcutDistance: shortcutDistance ?? this.shortcutDistance,
      attractionVisitPoints: attractionVisitPoints,
      districtCompletionPoints: districtCompletionPoints,
      repeatVisitTickets: repeatVisitTickets,
      firstVisitorTickets: firstVisitorTickets,
      maxConflictEvents: maxConflictEvents ?? this.maxConflictEvents,
      board: board,
      attractions: attractions,
    );
  }
}
