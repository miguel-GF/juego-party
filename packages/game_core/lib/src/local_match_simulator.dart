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
          tickets: this.config.initialTickets,
        ),
    ];
    _attractions = <String, _MutableAttraction>{
      for (final attraction in this.config.attractions)
        attraction.id: _MutableAttraction(definition: attraction),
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
  late final Map<String, _MutableAttraction> _attractions;

  MatchStatus _status = MatchStatus.lobby;
  int _roundNumber = 0;
  int _turnNumber = 0;
  int _conflictEvents = 0;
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
      for (final player in _players) {
        _runTurn(player);
      }
      _addEvent('ROUND_COMPLETED', <String, Object?>{'roundNumber': round});
      _runMinigame(round);
    }

    _completeMatch();
    return snapshot;
  }

  void _runTurn(_MutablePlayer player) {
    _activePlayerId = player.id;
    _turnNumber++;
    final strategy = _strategies[player.id]!;
    var roll = _random.nextInt(6) + 1;
    final routeOffer = RouteOffer(
      player: _playerView(player),
      cost: config.shortcutCost,
      distance: config.shortcutDistance,
    );
    final shortcut =
        strategy.useShortcut(routeOffer) &&
        player.tickets >= config.shortcutCost;
    if (shortcut) {
      player.tickets -= config.shortcutCost;
      roll += config.shortcutDistance;
      _addEvent('SHORTCUT_USED', <String, Object?>{
        'playerId': player.id,
        'cost': config.shortcutCost,
        'distance': config.shortcutDistance,
      });
    }
    _addEvent('DICE_ROLLED', <String, Object?>{
      'playerId': player.id,
      'value': roll,
      'shortcut': shortcut,
      'turnNumber': _turnNumber,
    });

    final oldPosition = player.position;
    player.position = (player.position + roll) % config.boardSize;
    if (oldPosition + roll >= config.boardSize) {
      player.tickets += config.startBonusTickets;
      _addEvent('START_BONUS_GRANTED', <String, Object?>{
        'playerId': player.id,
        'amount': config.startBonusTickets,
      });
    }
    _addEvent('PLAYER_MOVED', <String, Object?>{
      'playerId': player.id,
      'from': oldPosition,
      'to': player.position,
    });

    _resolveTile(player, config.board[player.position]);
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
      case AttractionTile(:final attractionId):
        _resolveAttraction(player, attractionId);
      case EventTile():
        _resolveEvent(player);
      case TicketTile(:final amount):
        player.tickets += amount;
        _addEvent('TICKETS_GRANTED', <String, Object?>{
          'playerId': player.id,
          'amount': amount,
          'reason': 'TICKET_KIOSK',
        });
      case PhotoTile(:final points):
        player.memoryPoints += points;
        _addEvent('PHOTO_CAPTURED', <String, Object?>{
          'playerId': player.id,
          'points': points,
        });
      case FestivalTile():
        player.tickets++;
        _addEvent('FESTIVAL_JOINED', <String, Object?>{
          'playerId': player.id,
          'tickets': 1,
        });
      case RestTile():
        player.tickets++;
        _addEvent('REST_BONUS', <String, Object?>{
          'playerId': player.id,
          'tickets': 1,
        });
    }
  }

  void _resolveAttraction(_MutablePlayer player, String attractionId) {
    final attraction = _attractions[attractionId]!;
    if (player.visitedAttractionIds.add(attractionId)) {
      player.memoryPoints += config.attractionVisitPoints;
      final firstVisit = attraction.firstVisitorPlayerId == null;
      if (firstVisit) {
        attraction.firstVisitorPlayerId = player.id;
        player.tickets += config.firstVisitorTickets;
      }
      final completed = _completedDistricts(
        player,
      ).contains(attraction.definition.districtId);
      if (completed) player.memoryPoints += config.districtCompletionPoints;
      _addEvent('ATTRACTION_VISITED', <String, Object?>{
        'playerId': player.id,
        'attractionId': attractionId,
        'firstVisitor': firstVisit,
        'memoryPoints':
            config.attractionVisitPoints +
            (completed ? config.districtCompletionPoints : 0),
      });
    } else {
      player.tickets += config.repeatVisitTickets;
      _addEvent('ATTRACTION_REVISITED', <String, Object?>{
        'playerId': player.id,
        'attractionId': attractionId,
        'tickets': config.repeatVisitTickets,
      });
    }
  }

  void _resolveEvent(_MutablePlayer player) {
    final eventId = switch (_random.nextInt(5)) {
      0 => 'GOOD_WEATHER',
      1 => 'RECOVERY_ROUTE',
      2 => 'PHOTO_OPPORTUNITY',
      3 => 'FESTIVAL_PASS',
      _ => 'STRATEGIC_SABOTAGE',
    };
    if (eventId == 'STRATEGIC_SABOTAGE' &&
        _conflictEvents < config.maxConflictEvents) {
      final targets = _eventTargets(player);
      final selected = _strategies[player.id]!.chooseEventTarget(
        EventOffer(
          actor: _playerView(player),
          eventId: eventId,
          targets: targets,
        ),
      );
      final targetId =
          selected != null &&
              targets.any((target) => target.playerId == selected)
          ? selected
          : _defaultEventTarget(targets)?.playerId;
      if (targetId != null) {
        final target = _player(targetId);
        final stolen = _min(2, target.tickets);
        target.tickets -= stolen;
        player.tickets += stolen;
        _conflictEvents++;
        _addEvent('STRATEGIC_SABOTAGE', <String, Object?>{
          'actorId': player.id,
          'targetId': target.id,
          'amount': stolen,
          'count': _conflictEvents,
        });
        return;
      }
    }

    final recovery = _isLast(player);
    final resolvedId = recovery ? 'RECOVERY_ROUTE' : eventId;
    final tickets = switch (resolvedId) {
      'GOOD_WEATHER' => 2,
      'RECOVERY_ROUTE' => 2,
      'FESTIVAL_PASS' => 1,
      _ => 0,
    };
    if (resolvedId == 'PHOTO_OPPORTUNITY') player.memoryPoints++;
    player.tickets += tickets;
    _addEvent('EVENT_RESOLVED', <String, Object?>{
      'playerId': player.id,
      'eventId': resolvedId,
      'tickets': tickets,
      'memoryPoints': resolvedId == 'PHOTO_OPPORTUNITY' ? 1 : 0,
      'recovery': recovery,
    });
  }

  List<EventTarget> _eventTargets(_MutablePlayer actor) {
    return <EventTarget>[
      for (final player in _players)
        if (player.id != actor.id)
          EventTarget(
            playerId: player.id,
            tickets: player.tickets,
            totalScore: _totalScore(player),
          ),
    ];
  }

  EventTarget? _defaultEventTarget(List<EventTarget> targets) {
    if (targets.isEmpty) return null;
    final ordered = [...targets]
      ..sort((a, b) {
        final score = b.totalScore.compareTo(a.totalScore);
        return score == 0 ? a.playerId.compareTo(b.playerId) : score;
      });
    return ordered.first;
  }

  void _runMinigame(int round) {
    final minigameId = 'MG-0${((round - 1) % 3) + 1}';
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
    for (var index = 0; index < ranked.length; index++) {
      final player = ranked[index];
      final placementPoints = ranked.length - index;
      player.minigamePlacementPoints += placementPoints;
      _addEvent('MINIGAME_RANKED', <String, Object?>{
        'roundNumber': round,
        'minigameId': minigameId,
        'playerId': player.id,
        'score': scores[player.id],
        'placement': index + 1,
        'points': placementPoints,
      });
    }
  }

  void _completeMatch() {
    final ranked = [..._players]
      ..sort((a, b) {
        final score = _totalScore(b).compareTo(_totalScore(a));
        if (score != 0) return score;
        final placement = b.minigamePlacementPoints.compareTo(
          a.minigamePlacementPoints,
        );
        if (placement != 0) return placement;
        final tickets = b.tickets.compareTo(a.tickets);
        return tickets == 0 ? a.id.compareTo(b.id) : tickets;
      });
    _result = MatchResult(<PlayerStanding>[
      for (var index = 0; index < ranked.length; index++)
        PlayerStanding(
          playerId: ranked[index].id,
          rank: index + 1,
          totalScore: _totalScore(ranked[index]),
          memoryPoints: ranked[index].memoryPoints,
          minigamePlacementPoints: ranked[index].minigamePlacementPoints,
          tickets: ranked[index].tickets,
        ),
    ]);
    _activePlayerId = null;
    _status = MatchStatus.completed;
    _addEvent('MATCH_COMPLETED', <String, Object?>{
      'winnerId': _result!.winner.playerId,
    });
  }

  PlayerView _playerView(_MutablePlayer player) {
    return PlayerView(
      playerId: player.id,
      tickets: player.tickets,
      totalScore: _totalScore(player),
      memoryPoints: player.memoryPoints,
      isLeader: _isLeader(player),
      visitedAttractionIds: player.visitedAttractionIds.toList(),
      completedDistricts: _completedDistricts(player),
    );
  }

  bool _isLeader(_MutablePlayer player) {
    final maxScore = _players.map(_totalScore).reduce(_max);
    return _totalScore(player) == maxScore;
  }

  bool _isLast(_MutablePlayer player) {
    final minScore = _players.map(_totalScore).reduce(_min);
    return _totalScore(player) == minScore;
  }

  List<String> _completedDistricts(_MutablePlayer player) {
    final districts = _attractions.values
        .map((attraction) => attraction.definition.districtId)
        .toSet();
    return districts
        .where(
          (district) => _attractions.values
              .where(
                (attraction) => attraction.definition.districtId == district,
              )
              .every(
                (attraction) => player.visitedAttractionIds.contains(
                  attraction.definition.id,
                ),
              ),
        )
        .toList()
      ..sort();
  }

  int _totalScore(_MutablePlayer player) =>
      player.memoryPoints + player.minigamePlacementPoints;

  _MutablePlayer _player(String id) =>
      _players.firstWhere((player) => player.id == id);

  MatchSnapshot _snapshot() {
    final attractions = <AttractionSnapshot>[
      for (final attraction in _attractions.values)
        AttractionSnapshot(
          id: attraction.definition.id,
          districtId: attraction.definition.districtId,
          name: attraction.definition.name,
          firstVisitorPlayerId: attraction.firstVisitorPlayerId,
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
            tickets: player.tickets,
            visitedAttractionIds: player.visitedAttractionIds.toList(),
            completedDistricts: _completedDistricts(player),
            memoryPoints: player.memoryPoints,
            minigamePlacementPoints: player.minigamePlacementPoints,
          ),
      ],
      attractions: attractions,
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
    required this.tickets,
  });

  final String id;
  final String displayName;
  final bool isBot;
  int position = 0;
  int tickets;
  final Set<String> visitedAttractionIds = <String>{};
  int memoryPoints = 0;
  int minigamePlacementPoints = 0;
}

class _MutableAttraction {
  _MutableAttraction({required this.definition});

  final AttractionDefinition definition;
  String? firstVisitorPlayerId;
}
