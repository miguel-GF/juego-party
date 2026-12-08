import 'package:casilla_caos_domain/game_domain.dart';
import 'package:test/test.dart';

void main() {
  test('la configuracion beta conserva el contrato turistico del tablero', () {
    final config = GameConfig.beta();

    expect(config.players, 4);
    expect(config.rounds, 6);
    expect(config.board, hasLength(16));
    expect(config.attractions, hasLength(8));
    expect(config.board.whereType<AttractionTile>(), hasLength(8));
    expect(config.board.whereType<EventTile>(), hasLength(3));
    expect(config.board.whereType<TicketTile>(), hasLength(1));
    expect(config.board.whereType<PhotoTile>(), hasLength(1));
    expect(config.board.whereType<FestivalTile>(), hasLength(1));
    expect(config.board.whereType<RestTile>(), hasLength(1));
  });

  test('copyWith permite ajustar el balance sin tocar el tablero', () {
    final base = GameConfig.beta();
    final tuned = base.copyWith(
      initialTickets: 5,
      shortcutCost: 3,
      maxConflictEvents: 1,
    );

    expect(tuned.initialTickets, 5);
    expect(tuned.shortcutCost, 3);
    expect(tuned.maxConflictEvents, 1);
    expect(
      tuned.board.map((tile) => tile.id).toList(),
      base.board.map((tile) => tile.id).toList(),
    );
    expect(
      tuned.attractions.map((attraction) => attraction.id).toList(),
      base.attractions.map((attraction) => attraction.id).toList(),
    );
  });
}
