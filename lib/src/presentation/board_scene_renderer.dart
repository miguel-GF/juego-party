import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

import 'character_visual.dart';
import 'board_visual_model.dart';
import 'isometric_projection.dart';

class BoardSceneRenderer {
  BoardSceneRenderer({
    required this.config,
    CharacterVisualRenderer? characterRenderer,
  }) : projection = IsometricProjection(
         origin: config.centerGrid,
         stepX: config.stepX,
         stepY: config.stepY,
       ),
       _characterRenderer =
           characterRenderer ?? const PrimitiveCharacterVisualRenderer();

  final BoardVisualConfig config;
  final IsometricProjection projection;
  final CharacterVisualRenderer _characterRenderer;
  final Map<String, _TokenMotion> _motions = <String, _TokenMotion>{};
  BoardVisualSnapshot _snapshot = BoardVisualSnapshot(players: const []);
  double _elapsed = 0;

  void updateSnapshot(BoardVisualSnapshot snapshot) {
    for (final player in snapshot.players) {
      final motion = _motions.putIfAbsent(
        player.id,
        () => _TokenMotion(position: _safePosition(player.position)),
      );
      final target = _safePosition(player.position);
      if (motion.targetPosition != target) {
        motion.fromPosition = motion.targetPosition;
        motion.targetPosition = target;
        motion.progress = 0;
      }
    }
    _motions.removeWhere(
      (id, _) => !snapshot.players.any((player) => player.id == id),
    );
    _snapshot = snapshot;
  }

  void update(double dt) {
    _elapsed += dt;
    for (final motion in _motions.values) {
      motion.progress = math.min(1, motion.progress + dt / .24);
    }
  }

  void render(ui.Canvas canvas, ui.Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, size.width, size.height),
      ui.Paint()..color = config.background,
    );

    final scale = math.min(size.width, size.height) / config.scaleBaseline;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale, scale);
    _renderDiorama(canvas);
    canvas.restore();
  }

  void _renderDiorama(ui.Canvas canvas) {
    final tileIndices =
        List<int>.generate(config.tiles.length, (index) => index)..sort(
          (a, b) => projection
              .depth(config.tiles[a].gridPosition)
              .compareTo(projection.depth(config.tiles[b].gridPosition)),
        );

    canvas.drawOval(
      ui.Rect.fromCenter(
        center: const ui.Offset(0, 8),
        width: config.deckWidth,
        height: config.deckHeight,
      ),
      ui.Paint()..color = config.deckShadow,
    );

    for (final index in tileIndices) {
      final center = projection.project(config.tiles[index].gridPosition);
      canvas.drawPath(
        projection.diamond(
          center + ui.Offset(0, config.tileElevation),
          halfWidth: config.tileHalfWidth,
          halfHeight: config.tileHalfHeight,
        ),
        ui.Paint()..color = const ui.Color(0x55000000),
      );
    }

    for (final index in tileIndices) {
      final tile = config.tiles[index];
      final center = projection.project(tile.gridPosition);
      final top = projection.diamond(
        center,
        halfWidth: config.tileHalfWidth,
        halfHeight: config.tileHalfHeight,
      );
      canvas.drawPath(
        projection.sideFace(
          center,
          halfWidth: config.tileHalfWidth,
          halfHeight: config.tileHalfHeight,
          elevation: config.tileElevation,
        ),
        ui.Paint()..color = _shade(tile.color, .62),
      );
      canvas.drawPath(top, ui.Paint()..color = tile.color);
      canvas.drawPath(
        top,
        ui.Paint()
          ..color = const ui.Color(0x66FFFFFF)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      _drawTileMarker(canvas, center, tile.marker);
    }

    _drawCenterPodium(canvas);

    final players = <BoardVisualPlayer>[..._snapshot.players]
      ..sort((a, b) => _visualPosition(a).dy.compareTo(_visualPosition(b).dy));
    for (final player in players) {
      final motion = _motions[player.id];
      if (motion == null) continue;
      _characterRenderer.render(
        canvas,
        position: _visualPosition(player) + _laneOffset(player.seat),
        color: player.color,
        skinId: player.skinId,
        elapsed: _elapsed + _stablePhase(player.id),
        jumpProgress: motion.progress,
      );
    }
  }

  void _drawCenterPodium(ui.Canvas canvas) {
    final center = projection.project(config.centerGrid);
    canvas.drawPath(
      projection.diamond(
        center + const ui.Offset(0, 11),
        halfWidth: config.centerHalfWidth,
        halfHeight: config.centerHalfHeight,
      ),
      ui.Paint()..color = const ui.Color(0x55000000),
    );
    canvas.drawPath(
      projection.sideFace(
        center,
        halfWidth: config.centerHalfWidth,
        halfHeight: config.centerHalfHeight,
        elevation: config.centerElevation,
      ),
      ui.Paint()..color = config.centerSide,
    );
    final top = projection.diamond(
      center,
      halfWidth: config.centerHalfWidth,
      halfHeight: config.centerHalfHeight,
    );
    canvas.drawPath(top, ui.Paint()..color = config.centerTop);
    canvas.drawPath(
      top,
      ui.Paint()
        ..color = const ui.Color(0x66FFFFFF)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    _drawText(canvas, config.title, center + const ui.Offset(0, -5), 13);
    _drawText(
      canvas,
      config.subtitle,
      center + const ui.Offset(0, 12),
      14,
      color: const ui.Color(0xFFFFD166),
    );
    if (_snapshot.roll != null) {
      _drawText(
        canvas,
        'DADO ${_snapshot.roll}',
        center + const ui.Offset(0, 28),
        8,
        color: const ui.Color(0xB3FFFFFF),
      );
    }
  }

  void _drawTileMarker(
    ui.Canvas canvas,
    ui.Offset center,
    BoardVisualMarker marker,
  ) {
    final paint = ui.Paint()..color = const ui.Color(0x99FFFFFF);
    switch (marker) {
      case BoardVisualMarker.start:
        canvas.drawCircle(center + const ui.Offset(0, -1), 7, paint);
      case BoardVisualMarker.business:
        canvas.drawRect(
          ui.Rect.fromCenter(
            center: center + const ui.Offset(0, -1),
            width: 11,
            height: 8,
          ),
          paint,
        );
      case BoardVisualMarker.event:
        canvas.drawCircle(center + const ui.Offset(0, -1), 6, paint);
        canvas.drawCircle(
          center + const ui.Offset(0, -1),
          2,
          ui.Paint()..color = const ui.Color(0xFF5E3A8D),
        );
      case BoardVisualMarker.market:
        canvas.drawRect(
          ui.Rect.fromCenter(
            center: center + const ui.Offset(0, -1),
            width: 12,
            height: 6,
          ),
          paint,
        );
      case BoardVisualMarker.tax:
      case BoardVisualMarker.bonus:
      case BoardVisualMarker.sabotage:
      case BoardVisualMarker.rest:
        canvas.drawCircle(center + const ui.Offset(0, -1), 4, paint);
      case BoardVisualMarker.none:
        break;
    }
  }

  ui.Offset _visualPosition(BoardVisualPlayer player) {
    final motion = _motions[player.id]!;
    final from = _projectPathPosition(motion.fromPosition);
    final to = _projectPathPosition(motion.targetPosition);
    return ui.Offset.lerp(
      from,
      to,
      Curves.easeOutBack.transform(motion.progress),
    )!;
  }

  int _safePosition(int position) {
    if (config.path.isEmpty) return 0;
    return position.clamp(0, config.path.length - 1).toInt();
  }

  ui.Offset _projectPathPosition(int position) {
    if (config.path.isEmpty) return ui.Offset.zero;
    return projection.project(config.path[_safePosition(position)]);
  }

  double _stablePhase(String id) =>
      (id.codeUnits.fold<int>(0, (sum, value) => sum + value) % 10) / 10;

  ui.Offset _laneOffset(int seat) {
    final column = seat % 2;
    final row = seat ~/ 2;
    return ui.Offset(column * 12 - 6, row * 8 - 4);
  }

  void _drawText(
    ui.Canvas canvas,
    String text,
    ui.Offset center,
    double fontSize, {
    ui.Color color = const ui.Color(0xFFFFFFFF),
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      center - ui.Offset(painter.width / 2, painter.height / 2),
    );
  }

  ui.Color _shade(ui.Color color, double factor) {
    return ui.Color.fromARGB(
      (color.a * 255).round().clamp(0, 255).toInt(),
      (color.r * 255 * factor).round().clamp(0, 255).toInt(),
      (color.g * 255 * factor).round().clamp(0, 255).toInt(),
      (color.b * 255 * factor).round().clamp(0, 255).toInt(),
    );
  }
}

class _TokenMotion {
  _TokenMotion({required int position})
    : fromPosition = position,
      targetPosition = position;

  int fromPosition;
  int targetPosition;
  double progress = 1;
}
