import 'dart:ui' as ui;

import 'package:casilla_caos/src/presentation/board_visual_model.dart';
import 'package:casilla_caos/src/presentation/casilla_caos_board_game.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('escena 2.5D mantiene su composicion visual', (tester) async {
    final game = CasillaCaosBoardGame(
      config: BoardVisualConfig(
        tiles: <BoardVisualTile>[
          for (
            var index = 0;
            index < BoardVisualConfig.standardPerimeter.length;
            index++
          )
            BoardVisualTile(
              gridPosition: BoardVisualConfig.standardPerimeter[index],
              color: <ui.Color>[
                const ui.Color(0xFF8B5CF6),
                const ui.Color(0xFF3E8ED0),
                const ui.Color(0xFF9C67D5),
                const ui.Color(0xFF19A974),
              ][index % 4],
              marker: index == 0
                  ? BoardVisualMarker.start
                  : index % 3 == 0
                  ? BoardVisualMarker.event
                  : BoardVisualMarker.business,
            ),
        ],
        path: BoardVisualConfig.standardPerimeter,
      ),
      initialSnapshot: BoardVisualSnapshot(
        players: <BoardVisualPlayer>[
          const BoardVisualPlayer(
            id: 'player-1',
            seat: 0,
            position: 0,
            color: ui.Color(0xFF4F7CFF),
          ),
          const BoardVisualPlayer(
            id: 'player-2',
            seat: 1,
            position: 0,
            color: ui.Color(0xFFFF5E7A),
            skinId: 'neon',
          ),
          const BoardVisualPlayer(
            id: 'player-3',
            seat: 2,
            position: 8,
            color: ui.Color(0xFFFFB83D),
            skinId: 'sunset',
          ),
          const BoardVisualPlayer(
            id: 'player-4',
            seat: 3,
            position: 12,
            color: ui.Color(0xFF36C991),
          ),
        ],
        roll: 4,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xFF10152C),
          body: Center(
            child: SizedBox(
              width: 360,
              height: 360,
              child: GameWidget(game: game),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await expectLater(
      find.byWidgetPredicate((widget) => widget is GameWidget),
      matchesGoldenFile('goldens/board_scene_2_5d.png'),
    );
  });

  testWidgets('cámara dinámica muestra reacción y monedas', (tester) async {
    final game = CasillaCaosBoardGame(
      config: BoardVisualConfig(
        tiles: <BoardVisualTile>[
          for (
            var index = 0;
            index < BoardVisualConfig.standardPerimeter.length;
            index++
          )
            BoardVisualTile(
              gridPosition: BoardVisualConfig.standardPerimeter[index],
              color: <ui.Color>[
                const ui.Color(0xFF8B5CF6),
                const ui.Color(0xFF3E8ED0),
                const ui.Color(0xFF9C67D5),
                const ui.Color(0xFF19A974),
              ][index % 4],
              marker: index == 0
                  ? BoardVisualMarker.start
                  : index % 3 == 0
                  ? BoardVisualMarker.event
                  : BoardVisualMarker.business,
            ),
        ],
        path: BoardVisualConfig.standardPerimeter,
      ),
      initialSnapshot: BoardVisualSnapshot(
        players: const <BoardVisualPlayer>[
          BoardVisualPlayer(
            id: 'player-1',
            seat: 0,
            position: 0,
            color: ui.Color(0xFF4F7CFF),
          ),
          BoardVisualPlayer(
            id: 'player-2',
            seat: 1,
            position: 8,
            color: ui.Color(0xFFFF5E7A),
            characterId: 'bot',
            skinId: 'neon',
            reaction: BoardAvatarReaction.happy,
          ),
          BoardVisualPlayer(
            id: 'player-3',
            seat: 2,
            position: 12,
            color: ui.Color(0xFFFFB83D),
            characterId: 'místico',
            skinId: 'sunset',
            reaction: BoardAvatarReaction.shocked,
          ),
        ],
        activePlayerId: 'player-2',
        cameraMode: BoardCameraMode.dynamic,
        cameraStage: BoardCameraStage.moving,
        effect: const BoardSceneEffect(
          sequence: 1,
          kind: BoardSceneEffectKind.coins,
          sourcePlayerId: 'player-3',
          targetPlayerId: 'player-2',
          amount: 8,
        ),
        roll: 5,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xFF10152C),
          body: Center(
            child: SizedBox(
              width: 360,
              height: 360,
              child: GameWidget(game: game),
            ),
          ),
        ),
      ),
    );
    for (var frame = 0; frame < 35; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    await expectLater(
      find.byWidgetPredicate((widget) => widget is GameWidget),
      matchesGoldenFile('goldens/board_scene_dynamic_camera.png'),
    );
  });
}
