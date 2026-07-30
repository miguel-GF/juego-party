import 'package:casilla_caos_domain/game_domain.dart';

import 'balanced_bot_strategy.dart';
import 'seeded_random.dart';

class LocalMatchSimulatorFactory implements MatchSimulatorFactory {
  LocalMatchSimulatorFactory({this.config});

  final GameConfig? config;

  @override
  MatchSimulator create({required String matchId, required int seed}) {
    return LocalMatchSimulator(matchId: matchId, seed: seed, config: config);
  }
}

class LocalMatchSimulator implements MatchSimulator {
  LocalMatchSimulator({
    required this.matchId,
    required int seed,
    GameConfig? config,
    Map<String, PlayerStrategy>? strategies,
  }) : config = config ?? GameConfig.beta(),
       _random = SeededRandom(seed),
       _strategies = strategies ?? <String, PlayerStrategy>{} {
    if (this.config.players < 2 || this.config.players > 4) {
      throw ArgumentError.value(
        this.config.players,
        'config.players',
        'La beta admite entre 2 y 4 jugadores.',
      );
    }
    if (this.config.board.length != this.config.boardSize) {
      throw ArgumentError(
        'El tablero debe tener exactamente boardSize casillas.',
      );
    }

    _players = <_MutablePlayer>[
      for (var index = 0; index < this.config.players; index++)
        _MutablePlayer(
          id: 'player-${index + 1}',
          displayName: 'Jugador ${index + 1}',
          isBot: true,
          cash: this.config.initialCash,
        ),
    ];
    _properties = <String, _MutableProperty>{
      for (final property in this.config.properties)
        property.id: _MutableProperty(definition: property),
    };
    for (final player in _players) {
      _strategies.putIfAbsent(player.id, () => BalancedBotStrategy(_random));
    }
  }

  final String matchId;
  final GameConfig config;
  final SeededRandom _random;
  final Map<String, PlayerStrategy> _strategies;
  final List<GameEvent> _events = <GameEvent>[];
  late final List<_MutablePlayer> _players;
  late final Map<String, _MutableProperty> _properties;

  MatchStatus _status = MatchStatus.lobby;
  int _roundNumber = 0;
  int _turnNumber = 0;
  String? _activePlayerId;
  MatchResult? _result;

  @override
  MatchSnapshot get snapshot => _snapshot();

  @override
  MatchSnapshot runToCompletion() {
    if (_status == MatchStatus.completed) return snapshot;

    _status = MatchStatus.running;
    _addEvent('MATCH_STARTED', <String, Object?>{
      'matchId': matchId,
      'players': _players.length,
    });

    for (var round = 1; round <= config.rounds; round++) {
      _roundNumber = round;
      final order = _rotatedOrder(round);
      for (final player in order) {
        _runTurn(player);
      }
      _addEvent('ROUND_COMPLETED', <String, Object?>{'roundNumber': round});
      if (round % 2 == 0) _runMinigame(round);
    }

    _completeMatch();
    return snapshot;
  }

  List<_MutablePlayer> _rotatedOrder(int round) {
    final rotation = (round - 1) % _players.length;
    return <_MutablePlayer>[
      for (var index = 0; index < _players.length; index++)
        _players[(index + rotation) % _players.length],
    ];
  }

  void _runTurn(_MutablePlayer player) {
    _activePlayerId = player.id;
    _turnNumber++;
    final roll = _random.nextInt(6) + 1;
    _addEvent('DICE_ROLLED', <String, Object?>{
      'playerId': player.id,
      'value': roll,
      'turnNumber': _turnNumber,
    });

    final oldPosition = player.position;
    player.position = (player.position + roll) % config.boardSize;
    if (oldPosition + roll >= config.boardSize) {
      player.cash += config.startBonus;
    }
    _addEvent('PLAYER_MOVED', <String, Object?>{
      'playerId': player.id,
      'from': oldPosition,
      'to': player.position,
    });

    final tile = config.board[player.position];
    _resolveTile(player, tile);
    _addEvent('TURN_END', <String, Object?>{
      'playerId': player.id,
      'turnNumber': _turnNumber,
    });
  }

  void _resolveTile(_MutablePlayer player, TileDefinition tile) {
    _addEvent('TILE_RESOLVED', <String, Object?>{
      'playerId': player.id,
      'tileId': tile.id,
    });
    switch (tile) {
      case StartTile():
        break;
      case BusinessTile(:final propertyId):
        _resolveBusiness(player, propertyId);
      case EventTile():
        _resolveEvent(player);
      case MarketTile():
        _resolveMarket(player);
      case TaxTile():
        _settleDebt(player, config.taxAmount, reason: 'TAX_PAID');
      case BonusTile():
        player.cash += config.bonusAmount;
        _addEvent('BONUS_GRANTED', <String, Object?>{
          'playerId': player.id,
          'amount': config.bonusAmount,
        });
      case SabotageTile():
        _resolveSabotage(player, config.sabotageAmount);
      case RestTile():
        break;
    }
  }

  void _resolveBusiness(_MutablePlayer player, String propertyId) {
    final property = _properties[propertyId]!;
    if (property.ownerPlayerId == null) {
      final offer = PropertyOffer(
        player: _playerView(player),
        propertyId: propertyId,
        price: property.definition.price,
        canAfford: player.cash >= property.definition.price,
        completesDistrict: _completesDistrict(player, propertyId),
      );
      _addEvent('PROPERTY_OFFERED', <String, Object?>{
        'playerId': player.id,
        'propertyId': propertyId,
      });
      final strategy = _strategies[player.id]!;
      if (strategy.chooseProperty(offer) == PropertyDecision.buy &&
          offer.canAfford) {
        player.cash -= property.definition.price;
        property.ownerPlayerId = player.id;
        property.acquiredTurn = _turnNumber;
        player.propertyIds.add(propertyId);
        _addEvent('PROPERTY_PURCHASED', <String, Object?>{
          'playerId': player.id,
          'propertyId': propertyId,
          'price': property.definition.price,
        });
      }
      return;
    }

    if (property.ownerPlayerId != player.id) {
      final owner = _player(property.ownerPlayerId!);
      final rent = _rentFor(property);
      final paid = _settleDebt(
        player,
        rent,
        creditor: owner,
        reason: 'RENT_PAID',
      );
      _addEvent('RENT_PAID', <String, Object?>{
        'payerId': player.id,
        'ownerId': owner.id,
        'amount': paid,
        'requestedAmount': rent,
      });
    }
  }

  int _rentFor(_MutableProperty property) {
    final owner = _player(property.ownerPlayerId!);
    final ownsDistrict = _properties.values
        .where(
          (candidate) =>
              candidate.definition.districtId == property.definition.districtId,
        )
        .every((candidate) => candidate.ownerPlayerId == owner.id);
    return ownsDistrict
        ? ((property.definition.baseRent * 3) + 1) ~/ 2
        : property.definition.baseRent;
  }

  void _resolveEvent(_MutablePlayer player) {
    final event = switch (_random.nextInt(4)) {
      0 => ('GOOD_TIP', 8),
      1 => ('UNEXPECTED_EXPENSE', -6),
      2 => ('BUSINESS_CLOSED', 3),
      _ => ('SURPRISE_INSPECTION', -5),
    };
    if (event.$2 >= 0) {
      player.cash += event.$2;
    } else {
      _settleDebt(player, -event.$2, reason: 'EVENT_PAID');
    }
    _addEvent('EVENT_RESOLVED', <String, Object?>{
      'playerId': player.id,
      'eventId': event.$1,
      'amount': event.$2,
    });
  }

  void _resolveMarket(_MutablePlayer player) {
    final decision = _strategies[player.id]!.chooseMarket(
      MarketOffer(player: _playerView(player)),
    );
    if (decision == MarketDecision.coins) {
      player.cash += 5;
    } else {
      player.protectedUntilRound = _roundNumber + 1;
    }
    _addEvent('MARKET_RESOLVED', <String, Object?>{
      'playerId': player.id,
      'decision': decision.name,
    });
  }

  void _resolveSabotage(_MutablePlayer actor, int amount) {
    final targets = _players
        .where(
          (player) =>
              player.id != actor.id && player.id != actor.lastSabotageTargetId,
        )
        .map(
          (player) => SabotageTarget(
            playerId: player.id,
            cash: player.cash,
            netWorth: _netWorth(player),
          ),
        )
        .toList();
    final chosen = _strategies[actor.id]!.chooseSabotageTarget(
      SabotageOffer(actor: _playerView(actor), targets: targets),
    );
    final targetId =
        chosen != null && targets.any((target) => target.playerId == chosen)
        ? chosen
        : _defaultSabotageTarget(targets)?.playerId;
    if (targetId == null) return;

    final target = _player(targetId);
    final stolen =
        target.protectedUntilRound != null &&
            target.protectedUntilRound! >= _roundNumber
        ? 0
        : _min(amount, target.cash);
    target.cash -= stolen;
    actor.cash += stolen;
    actor.lastSabotageTargetId = target.id;
    _addEvent('SABOTAGE_RESOLVED', <String, Object?>{
      'actorId': actor.id,
      'targetId': target.id,
      'amount': stolen,
    });
  }

  SabotageTarget? _defaultSabotageTarget(List<SabotageTarget> targets) {
    if (targets.isEmpty) return null;
    final ordered = [...targets]
      ..sort((a, b) {
        final result = b.netWorth.compareTo(a.netWorth);
        return result == 0 ? a.playerId.compareTo(b.playerId) : result;
      });
    return ordered.first;
  }

  int _settleDebt(
    _MutablePlayer debtor,
    int amount, {
    _MutablePlayer? creditor,
    required String reason,
  }) {
    if (amount <= 0) return 0;
    final paid = _min(debtor.cash, amount);
    debtor.cash -= paid;
    if (creditor != null) creditor.cash += paid;
    var remaining = amount - paid;
    if (remaining > 0 && debtor.propertyIds.isNotEmpty) {
      final properties =
          debtor.propertyIds.map((id) => _properties[id]!).toList()
            ..sort((a, b) {
              final price = a.definition.price.compareTo(b.definition.price);
              if (price != 0) return price;
              final acquired = (a.acquiredTurn ?? 0).compareTo(
                b.acquiredTurn ?? 0,
              );
              return acquired == 0
                  ? a.definition.id.compareTo(b.definition.id)
                  : acquired;
            });
      for (final property in properties) {
        if (remaining <= 0) break;
        remaining -= property.definition.price;
        property.ownerPlayerId = null;
        debtor.propertyIds.remove(property.definition.id);
        _addEvent('PROPERTY_REPOSSESSED', <String, Object?>{
          'playerId': debtor.id,
          'propertyId': property.definition.id,
          'reason': reason,
        });
      }
    }
    return paid;
  }

  void _runMinigame(int round) {
    final minigameId = 'MG-0${(round ~/ 2)}';
    _addEvent('MINIGAME_SELECTED', <String, Object?>{
      'roundNumber': round,
      'minigameId': minigameId,
    });
    final scores = <String, int>{
      for (final player in _players)
        player.id: _clamp(
          _strategies[player.id]!.minigameScore(
            MinigameContext(
              player: _playerView(player),
              minigameId: minigameId,
            ),
          ),
          0,
          100,
        ),
    };
    final ranked = [..._players]
      ..sort((a, b) {
        final score = scores[b.id]!.compareTo(scores[a.id]!);
        return score == 0 ? a.id.compareTo(b.id) : score;
      });
    const prizes = <int>[16, 11, 7, 4];
    for (var index = 0; index < ranked.length; index++) {
      final player = ranked[index];
      final prize = prizes[index];
      player.cash += prize;
      player.minigamePlacementPoints += ranked.length - index;
      _addEvent('MINIGAME_RANKED', <String, Object?>{
        'roundNumber': round,
        'minigameId': minigameId,
        'playerId': player.id,
        'score': scores[player.id],
        'placement': index + 1,
        'prize': prize,
      });
    }
  }

  void _completeMatch() {
    final ranked = [..._players]
      ..sort((a, b) {
        final netWorth = _netWorth(b).compareTo(_netWorth(a));
        if (netWorth != 0) return netWorth;
        final placement = b.minigamePlacementPoints.compareTo(
          a.minigamePlacementPoints,
        );
        if (placement != 0) return placement;
        final cash = b.cash.compareTo(a.cash);
        return cash == 0 ? a.id.compareTo(b.id) : cash;
      });
    _result = MatchResult(<PlayerStanding>[
      for (var index = 0; index < ranked.length; index++)
        PlayerStanding(
          playerId: ranked[index].id,
          rank: index + 1,
          netWorth: _netWorth(ranked[index]),
          cash: ranked[index].cash,
          minigamePlacementPoints: ranked[index].minigamePlacementPoints,
        ),
    ]);
    _activePlayerId = null;
    _status = MatchStatus.completed;
    _addEvent('MATCH_COMPLETED', <String, Object?>{
      'winnerId': _result!.winner.playerId,
    });
  }

  bool _completesDistrict(_MutablePlayer player, String propertyId) {
    final property = _properties[propertyId]!;
    final districtProperties = _properties.values.where(
      (candidate) =>
          candidate.definition.districtId == property.definition.districtId,
    );
    return districtProperties.every(
      (candidate) =>
          candidate.ownerPlayerId == player.id ||
          candidate.definition.id == propertyId,
    );
  }

  PlayerView _playerView(_MutablePlayer player) {
    return PlayerView(
      playerId: player.id,
      cash: player.cash,
      netWorth: _netWorth(player),
      isLeader: _isLeader(player),
      propertyIds: player.propertyIds,
      completedDistricts: _completedDistricts(player),
    );
  }

  bool _isLeader(_MutablePlayer player) {
    final max = _players.map(_netWorth).reduce(_max);
    return _netWorth(player) == max;
  }

  List<String> _completedDistricts(_MutablePlayer player) {
    final districts = _properties.values
        .map((property) => property.definition.districtId)
        .toSet();
    return districts
        .where(
          (district) => _properties.values
              .where((property) => property.definition.districtId == district)
              .every((property) => property.ownerPlayerId == player.id),
        )
        .toList()
      ..sort();
  }

  int _netWorth(_MutablePlayer player) {
    final propertyValue = player.propertyIds.fold<int>(
      0,
      (sum, propertyId) => sum + _properties[propertyId]!.definition.price,
    );
    return player.cash +
        propertyValue +
        (_completedDistricts(player).length * 10);
  }

  _MutablePlayer _player(String id) =>
      _players.firstWhere((player) => player.id == id);

  MatchSnapshot _snapshot() {
    final properties = <PropertySnapshot>[
      for (final property in _properties.values)
        PropertySnapshot(
          id: property.definition.id,
          districtId: property.definition.districtId,
          price: property.definition.price,
          baseRent: property.definition.baseRent,
          ownerPlayerId: property.ownerPlayerId,
          acquiredTurn: property.acquiredTurn,
        ),
    ];
    return MatchSnapshot(
      matchId: matchId,
      status: _status,
      roundNumber: _roundNumber,
      turnNumber: _turnNumber,
      activePlayerId: _activePlayerId,
      players: <PlayerSnapshot>[
        for (final player in _players)
          PlayerSnapshot(
            id: player.id,
            displayName: player.displayName,
            isBot: player.isBot,
            position: player.position,
            cash: player.cash,
            propertyIds: player.propertyIds,
            completedDistricts: _completedDistricts(player),
            minigamePlacementPoints: player.minigamePlacementPoints,
          ),
      ],
      properties: properties,
      eventHistory: _events,
      result: _result,
    );
  }

  void _addEvent(
    String type, [
    Map<String, Object?> data = const <String, Object?>{},
  ]) {
    _events.add(GameEvent(type, data: Map.unmodifiable(data)));
  }

  static int _min(int a, int b) => a < b ? a : b;

  static int _max(int a, int b) => a > b ? a : b;

  static int _clamp(int value, int min, int max) => value.clamp(min, max);
}

class _MutablePlayer {
  _MutablePlayer({
    required this.id,
    required this.displayName,
    required this.isBot,
    required this.cash,
  });

  final String id;
  final String displayName;
  final bool isBot;
  int position = 0;
  int cash;
  final List<String> propertyIds = <String>[];
  int minigamePlacementPoints = 0;
  int? protectedUntilRound;
  String? lastSabotageTargetId;
}

class _MutableProperty {
  _MutableProperty({required this.definition});

  final PropertyDefinition definition;
  String? ownerPlayerId;
  int? acquiredTurn;
}
