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
      hasLength(3),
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

    expect(first.result!.winner.netWorth, second.result!.winner.netWorth);
    expect(
      first.eventHistory.map((event) => event.type).toList(),
      second.eventHistory.map((event) => event.type).toList(),
    );
    expect(
      first.players.map((player) => player.cash).toList(),
      second.players.map((player) => player.cash).toList(),
    );
  });

  test(
    'las propiedades tienen un único dueño y el efectivo no es negativo',
    () {
      for (var seed = 1; seed <= 50; seed++) {
        final snapshot = LocalMatchSimulator(
          matchId: 'invariant-$seed',
          seed: seed,
        ).runToCompletion();
        final owners = <String, String>{};

        for (final player in snapshot.players) {
          expect(player.cash, greaterThanOrEqualTo(0));
          for (final propertyId in player.propertyIds) {
            expect(owners[propertyId], isNull);
            owners[propertyId] = player.id;
          }
        }
        for (final property in snapshot.properties) {
          expect(property.ownerPlayerId, owners[property.id]);
        }
      }
    },
  );

  test('la política de bot evita repetir objetivo consecutivo', () {
    final snapshot = LocalMatchSimulator(
      matchId: 'sabotage',
      seed: 7,
    ).runToCompletion();
    final lastTargetByActor = <String, String?>{};

    for (final event in snapshot.eventHistory.where(
      (event) => event.type == 'SABOTAGE_RESOLVED',
    )) {
      final actor = event.data['actorId']! as String;
      final target = event.data['targetId']! as String;
      expect(target, isNot(lastTargetByActor[actor]));
      lastTargetByActor[actor] = target;
    }
  });
}
