import 'dart:ui' as ui;

import 'package:casilla_caos/src/presentation/board_visual_model.dart';
import 'package:casilla_caos/src/presentation/isometric_projection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('la proyeccion isometrica mantiene un centro estable', () {
    const projection = IsometricProjection();

    expect(projection.project(const ui.Offset(2, 2)), Offset.zero);
    expect(projection.project(const ui.Offset(3, 2)), const ui.Offset(48, 26));
    expect(projection.depth(const ui.Offset(1, 4)), 5);
  });

  test('el modelo visual transporta skins sin tocar las reglas', () {
    final config = BoardVisualConfig(
      tiles: <BoardVisualTile>[
        const BoardVisualTile(
          gridPosition: ui.Offset(0, 0),
          color: ui.Color(0xFF4F7CFF),
          marker: BoardVisualMarker.start,
        ),
      ],
      path: BoardVisualConfig.standardPerimeter,
    );
    final snapshot = BoardVisualSnapshot(
      players: <BoardVisualPlayer>[
        const BoardVisualPlayer(
          id: 'player-1',
          position: 0,
          color: ui.Color(0xFF4F7CFF),
          seat: 1,
          skinId: 'neon',
        ),
      ],
      roll: 4,
    );

    expect(config.tiles.single.marker, BoardVisualMarker.start);
    expect(snapshot.players.single.skinId, 'neon');
    expect(snapshot.roll, 4);
  });
}
