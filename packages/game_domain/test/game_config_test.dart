import 'package:casilla_caos_domain/game_domain.dart';
import 'package:test/test.dart';

void main() {
  test('la configuración beta conserva el contrato del tablero', () {
    final config = GameConfig.beta();

    expect(config.players, 4);
    expect(config.rounds, 6);
    expect(config.board, hasLength(16));
    expect(config.properties, hasLength(8));
    expect(config.board.whereType<BusinessTile>(), hasLength(8));
    expect(config.board.whereType<EventTile>(), hasLength(2));
    expect(config.board.whereType<MarketTile>(), hasLength(1));
    expect(config.board.whereType<SabotageTile>(), hasLength(1));
  });

  test(
    'copyWith permite cambiar balance sin tocar la definición del tablero',
    () {
      final base = GameConfig.beta();
      final tuned = base.copyWith(initialCash: 120, sabotageAmount: 6);

      expect(tuned.initialCash, 120);
      expect(tuned.sabotageAmount, 6);
      expect(
        tuned.board.map((tile) => tile.id).toList(),
        base.board.map((tile) => tile.id).toList(),
      );
      expect(
        tuned.properties.map((property) => property.id).toList(),
        base.properties.map((property) => property.id).toList(),
      );
    },
  );
}
