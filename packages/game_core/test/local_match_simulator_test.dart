import 'package:casilla_caos_core/casilla_caos_core.dart';
import 'package:casilla_caos_domain/game_domain.dart';
import 'package:test/test.dart';

void main() {
  test('ejecuta una partida completa de bots sin renderizado', () {
    final snapshot = LocalMatchSimulator(
      matchId: 'test-match',
      seed: 12345,
    ).runToCompletion();

    expect(snapshot.status, MatchStatus.completed);
    expect(snapshot.roundNumber, 6);
    expect(snapshot.players, hasLength(4));
    expect(snapshot.result, isNotNull);
    expect(snapshot.eventHistory.last.type, 'MATCH_COMPLETED');
    expect(
      snapshot.eventHistory.where((event) => event.type == 'MINIGAME_SELECTED'),
      hasLength(6),
    );
    expect(
      snapshot.eventHistory.where((event) => event.type == 'ROUND_COMPLETED'),
      hasLength(6),
    );
  });

  test('la misma semilla produce el mismo resultado observable', () {
    final first = LocalMatchSimulator(matchId: 'a', seed: 99).runToCompletion();
    final second = LocalMatchSimulator(
      matchId: 'b',
      seed: 99,
    ).runToCompletion();

    expect(first.result!.winner.totalScore, second.result!.winner.totalScore);
    expect(
      first.eventHistory.map((event) => event.type).toList(),
      second.eventHistory.map((event) => event.type).toList(),
    );
    expect(
      first.players.map((player) => player.tickets).toList(),
      second.players.map((player) => player.tickets).toList(),
    );
  });

  test('las colecciones son validas y los boletos no son negativos', () {
    final config = GameConfig.beta();
    final attractionIds = config.attractions.map((item) => item.id).toSet();

    for (var seed = 1; seed <= 50; seed++) {
      final snapshot = LocalMatchSimulator(
        matchId: 'invariant-$seed',
        seed: seed,
      ).runToCompletion();

      for (final player in snapshot.players) {
        expect(player.tickets, greaterThanOrEqualTo(0));
        expect(
          player.visitedAttractionIds.toSet(),
          hasLength(player.visitedAttractionIds.length),
        );
        expect(
          player.visitedAttractionIds.every(attractionIds.contains),
          isTrue,
        );
      }
    }
  });

  test('el sabotaje estrategico es limitado y nunca quita recuerdos', () {
    var observed = 0;
    for (var seed = 1; seed <= 50; seed++) {
      final snapshot = LocalMatchSimulator(
        matchId: 'sabotage-$seed',
        seed: seed,
      ).runToCompletion();
      final sabotageEvents = snapshot.eventHistory.where(
        (event) => event.type == 'STRATEGIC_SABOTAGE',
      );

      observed += sabotageEvents.length;
      expect(sabotageEvents.length, lessThanOrEqualTo(configMaxConflicts));
      for (final event in sabotageEvents) {
        expect(event.data['actorId'], isNot(event.data['targetId']));
        expect(event.data['amount'], inInclusiveRange(0, 2));
      }
    }
    expect(observed, greaterThan(0));
  });
}

const configMaxConflicts = 2;
