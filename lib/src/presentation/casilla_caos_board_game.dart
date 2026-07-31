import 'dart:ui' as ui;

import 'package:flame/game.dart';

import 'board_scene_renderer.dart';
import 'board_visual_model.dart';

/// Flame host for the board scene.
///
/// Flutter owns the match state and sends immutable visual snapshots here.
/// Flame owns only timing and drawing, so online state, replay and skins can
/// later feed the same renderer without coupling rules to pixels.
class CasillaCaosBoardGame extends FlameGame {
  CasillaCaosBoardGame({
    required BoardVisualConfig config,
    required BoardVisualSnapshot initialSnapshot,
  }) : _renderer = BoardSceneRenderer(config: config) {
    _renderer.updateSnapshot(initialSnapshot);
  }

  final BoardSceneRenderer _renderer;

  void updateSnapshot(BoardVisualSnapshot snapshot) {
    _renderer.updateSnapshot(snapshot);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _renderer.update(dt);
  }

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    _renderer.render(canvas, ui.Size(size.x, size.y));
  }
}
