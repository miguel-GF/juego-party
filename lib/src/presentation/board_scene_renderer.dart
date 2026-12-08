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
  ui.Offset _cameraCenter = ui.Offset.zero;
  double _cameraZoom = 1;
  int _effectSequence = -1;
  double _effectElapsed = 10;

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
    final effect = snapshot.effect;
    if (effect != null && effect.sequence != _effectSequence) {
      _effectSequence = effect.sequence;
      _effectElapsed = 0;
    }
    _snapshot = snapshot;
  }

  void update(double dt) {
    _elapsed += dt;
    _effectElapsed += dt;
    for (final motion in _motions.values) {
      motion.progress = math.min(1, motion.progress + dt / .24);
    }
    _updateCamera(dt);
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
    canvas.scale(scale * _cameraZoom, scale * _cameraZoom);
    canvas.translate(-_cameraCenter.dx, -_cameraCenter.dy);
    _renderDiorama(canvas);
    canvas.restore();
  }

  void _updateCamera(double dt) {
    var targetCenter = ui.Offset.zero;
    var targetZoom = 1.0;
    final active = _activePlayer;
    if (_snapshot.cameraMode == BoardCameraMode.dynamic && active != null) {
      final position = _visualPosition(active) + _laneOffset(active.seat);
      // Looking slightly above the tile keeps the character's face centered.
      targetCenter = position + const ui.Offset(0, -12);
      targetZoom = switch (_snapshot.cameraStage) {
        BoardCameraStage.turn => 1.32,
        BoardCameraStage.moving => 1.58,
        BoardCameraStage.resolving => 1.46,
      };
    }
    final blend = 1 - math.exp(-dt * 5.5);
    _cameraCenter = ui.Offset.lerp(_cameraCenter, targetCenter, blend)!;
    _cameraZoom += (targetZoom - _cameraZoom) * blend;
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
      ..sort((a, b) {
        if (a.id == _snapshot.activePlayerId) return 1;
        if (b.id == _snapshot.activePlayerId) return -1;
        return _visualPosition(a).dy.compareTo(_visualPosition(b).dy);
      });
    for (final player in players) {
      final motion = _motions[player.id];
      if (motion == null) continue;
      final position = _visualPosition(player) + _laneOffset(player.seat);
      if (player.id == _snapshot.activePlayerId) {
        _drawActivePlayerHalo(canvas, position, player.color);
      }
      _characterRenderer.render(
        canvas,
        position: position,
        color: player.color,
        characterId: player.characterId,
        skinId: player.skinId,
        reaction: player.reaction,
        elapsed: _elapsed + _stablePhase(player.id),
        jumpProgress: motion.progress,
        isActive: player.id == _snapshot.activePlayerId,
      );
    }
    _drawSceneEffect(canvas);
  }

  void _drawSceneEffect(ui.Canvas canvas) {
    final effect = _snapshot.effect;
    if (effect == null || _effectElapsed > 1.45) return;
    if (effect.kind == BoardSceneEffectKind.none) return;
    if (effect.kind == BoardSceneEffectKind.shield) {
      final target = _playerPosition(effect.targetPlayerId);
      if (target == null) return;
      final progress = (_effectElapsed / 1.2).clamp(0.0, 1.0);
      canvas.drawCircle(
        target + const ui.Offset(0, -9),
        20 + progress * 15,
        ui.Paint()
          ..color = const ui.Color(
            0xFF7CFFEA,
          ).withValues(alpha: (1 - progress) * .85)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      return;
    }

    final source =
        _playerPosition(effect.sourcePlayerId) ?? const ui.Offset(0, -4);
    final target =
        _playerPosition(effect.targetPlayerId) ?? const ui.Offset(0, -4);
    if (effect.kind == BoardSceneEffectKind.impact) {
      _drawImpact(canvas, target);
      return;
    }
    if (effect.kind == BoardSceneEffectKind.celebration) {
      _drawCelebration(canvas, target);
      return;
    }

    for (var index = 0; index < 8; index++) {
      final raw = (_effectElapsed - index * .055) / .72;
      if (raw <= 0 || raw >= 1) continue;
      final progress = Curves.easeInOutCubic.transform(raw);
      final line = ui.Offset.lerp(source, target, progress)!;
      final arc = math.sin(progress * math.pi) * (20 + index % 3 * 4);
      final wobble = math.sin(progress * math.pi * 3 + index) * 4;
      final position = line + ui.Offset(wobble, -arc - 15);
      final alpha = math.sin(raw * math.pi).clamp(0.0, 1.0);
      canvas.drawCircle(
        position,
        4.5,
        ui.Paint()..color = const ui.Color(0xFFFFD166).withValues(alpha: alpha),
      );
      canvas.drawCircle(
        position + const ui.Offset(-1.3, -1.3),
        1.2,
        ui.Paint()
          ..color = const ui.Color(0xFFFFFFFF).withValues(alpha: alpha * .8),
      );
    }
  }

  ui.Offset? _playerPosition(String? id) {
    if (id == null) return null;
    for (final player in _snapshot.players) {
      if (player.id == id && _motions.containsKey(player.id)) {
        return _visualPosition(player) + _laneOffset(player.seat);
      }
    }
    return null;
  }

  void _drawImpact(ui.Canvas canvas, ui.Offset target) {
    final progress = (_effectElapsed / .75).clamp(0.0, 1.0);
    final paint = ui.Paint()
      ..color = const ui.Color(
        0xFFFF6B5E,
      ).withValues(alpha: (1 - progress) * .9)
      ..strokeWidth = 3;
    for (var index = 0; index < 8; index++) {
      final angle = index * math.pi / 4;
      final inner = 13 + progress * 8;
      final outer = 22 + progress * 23;
      canvas.drawLine(
        target +
            ui.Offset(math.cos(angle) * inner, math.sin(angle) * inner - 8),
        target +
            ui.Offset(math.cos(angle) * outer, math.sin(angle) * outer - 8),
        paint,
      );
    }
  }

  void _drawCelebration(ui.Canvas canvas, ui.Offset target) {
    final progress = (_effectElapsed / 1.2).clamp(0.0, 1.0);
    const colors = <ui.Color>[
      ui.Color(0xFFFFD166),
      ui.Color(0xFF7CFFEA),
      ui.Color(0xFFFF5E7A),
      ui.Color(0xFF8B5CF6),
    ];
    for (var index = 0; index < 14; index++) {
      final angle = index * math.pi * 2 / 14;
      final distance = 12 + progress * (30 + index % 4 * 5);
      final position =
          target +
          ui.Offset(
            math.cos(angle) * distance,
            math.sin(angle) * distance - 18 + progress * progress * 20,
          );
      canvas.drawCircle(
        position,
        2.5,
        ui.Paint()
          ..color = colors[index % colors.length].withValues(
            alpha: 1 - progress,
          ),
      );
    }
  }

  BoardVisualPlayer? get _activePlayer {
    for (final player in _snapshot.players) {
      if (player.id == _snapshot.activePlayerId) return player;
    }
    return null;
  }

  void _drawActivePlayerHalo(
    ui.Canvas canvas,
    ui.Offset position,
    ui.Color color,
  ) {
    final pulse = .82 + math.sin(_elapsed * 4) * .12;
    canvas.drawOval(
      ui.Rect.fromCenter(
        center: position + const ui.Offset(0, 9),
        width: 40 + pulse * 5,
        height: 16 + pulse * 2,
      ),
      ui.Paint()
        ..color = color.withValues(alpha: .22)
        ..style = ui.PaintingStyle.fill,
    );
    canvas.drawOval(
      ui.Rect.fromCenter(
        center: position + const ui.Offset(0, 9),
        width: 37,
        height: 14,
      ),
      ui.Paint()
        ..color = color.withValues(alpha: pulse)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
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
      case BoardVisualMarker.attraction:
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
      case BoardVisualMarker.ticket:
      case BoardVisualMarker.market:
        canvas.drawRect(
          ui.Rect.fromCenter(
            center: center + const ui.Offset(0, -1),
            width: 12,
            height: 6,
          ),
          paint,
        );
      case BoardVisualMarker.photo:
      case BoardVisualMarker.festival:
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
