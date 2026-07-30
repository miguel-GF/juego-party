import 'dart:collection';

sealed class TileDefinition {
  const TileDefinition(this.id);

  final String id;
}

final class StartTile extends TileDefinition {
  const StartTile(super.id);
}

final class BusinessTile extends TileDefinition {
  const BusinessTile(super.id, this.propertyId);

  final String propertyId;
}

final class EventTile extends TileDefinition {
  const EventTile(super.id);
}

final class MarketTile extends TileDefinition {
  const MarketTile(super.id);
}

final class TaxTile extends TileDefinition {
  const TaxTile(super.id, this.amount);

  final int amount;
}

final class BonusTile extends TileDefinition {
  const BonusTile(super.id, this.amount);

  final int amount;
}

final class SabotageTile extends TileDefinition {
  const SabotageTile(super.id, this.amount);

  final int amount;
}

final class RestTile extends TileDefinition {
  const RestTile(super.id);
}

class PropertyDefinition {
  const PropertyDefinition({
    required this.id,
    required this.districtId,
    required this.price,
    required this.baseRent,
  });

  final String id;
  final String districtId;
  final int price;
  final int baseRent;
}

/// Valores de balance y tablero configurables, no constantes del motor.
class GameConfig {
  GameConfig({
    required this.players,
    required this.rounds,
    required this.boardSize,
    required this.initialCash,
    required this.startBonus,
    required this.maxDecisionSeconds,
    required this.sabotageAmount,
    required this.taxAmount,
    required this.bonusAmount,
    required List<TileDefinition> board,
    required List<PropertyDefinition> properties,
  }) : board = UnmodifiableListView(board),
       properties = UnmodifiableListView(properties);

  factory GameConfig.beta() {
    final properties = <PropertyDefinition>[
      const PropertyDefinition(
        id: 'barrio_1',
        districtId: 'barrio',
        price: 20,
        baseRent: 4,
      ),
      const PropertyDefinition(
        id: 'barrio_2',
        districtId: 'barrio',
        price: 20,
        baseRent: 4,
      ),
      const PropertyDefinition(
        id: 'centro_1',
        districtId: 'centro',
        price: 25,
        baseRent: 5,
      ),
      const PropertyDefinition(
        id: 'centro_2',
        districtId: 'centro',
        price: 25,
        baseRent: 5,
      ),
      const PropertyDefinition(
        id: 'costa_1',
        districtId: 'costa',
        price: 30,
        baseRent: 6,
      ),
      const PropertyDefinition(
        id: 'costa_2',
        districtId: 'costa',
        price: 30,
        baseRent: 6,
      ),
      const PropertyDefinition(
        id: 'premium_1',
        districtId: 'premium',
        price: 35,
        baseRent: 7,
      ),
      const PropertyDefinition(
        id: 'premium_2',
        districtId: 'premium',
        price: 35,
        baseRent: 7,
      ),
    ];

    return GameConfig(
      players: 4,
      rounds: 6,
      boardSize: 16,
      initialCash: 100,
      startBonus: 15,
      maxDecisionSeconds: 8,
      sabotageAmount: 8,
      taxAmount: 8,
      bonusAmount: 10,
      properties: properties,
      board: <TileDefinition>[
        const StartTile('start'),
        const BusinessTile('business_barrio_1', 'barrio_1'),
        const EventTile('event_1'),
        const BusinessTile('business_barrio_2', 'barrio_2'),
        const MarketTile('market'),
        const BusinessTile('business_centro_1', 'centro_1'),
        const TaxTile('tax', 8),
        const BusinessTile('business_centro_2', 'centro_2'),
        const BonusTile('bonus', 10),
        const EventTile('event_2'),
        const BusinessTile('business_costa_1', 'costa_1'),
        const SabotageTile('sabotage', 8),
        const BusinessTile('business_costa_2', 'costa_2'),
        const RestTile('rest'),
        const BusinessTile('business_premium_1', 'premium_1'),
        const BusinessTile('business_premium_2', 'premium_2'),
      ],
    );
  }

  final int players;
  final int rounds;
  final int boardSize;
  final int initialCash;
  final int startBonus;
  final int maxDecisionSeconds;
  final int sabotageAmount;
  final int taxAmount;
  final int bonusAmount;
  final UnmodifiableListView<TileDefinition> board;
  final UnmodifiableListView<PropertyDefinition> properties;

  GameConfig copyWith({
    int? players,
    int? rounds,
    int? initialCash,
    int? startBonus,
    int? maxDecisionSeconds,
    int? sabotageAmount,
    int? taxAmount,
    int? bonusAmount,
  }) {
    return GameConfig(
      players: players ?? this.players,
      rounds: rounds ?? this.rounds,
      boardSize: boardSize,
      initialCash: initialCash ?? this.initialCash,
      startBonus: startBonus ?? this.startBonus,
      maxDecisionSeconds: maxDecisionSeconds ?? this.maxDecisionSeconds,
      sabotageAmount: sabotageAmount ?? this.sabotageAmount,
      taxAmount: taxAmount ?? this.taxAmount,
      bonusAmount: bonusAmount ?? this.bonusAmount,
      board: board,
      properties: properties,
    );
  }
}
