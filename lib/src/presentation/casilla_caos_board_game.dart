import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

/// Flame renderer for the playable board.
///
/// The rules remain in Flutter/domain code. This game only owns the visual
/// scene: an isometric projection, layered tile faces, shadows and character
/// placeholders that can later be replaced by sprites and skins.
class CasillaCaosBoardGame extends FlameGame {
  CasillaCaosBoardGame({
    required List<ui.Color> tileColors,
    List<int>? positions,
  }) : _tileColors = List<ui.Color>.unmodifiable(tileColors),
       _targetPositions = List<int>.filled(_playerCount, 0)
         ..setAll(0, positions ?? List<int>.filled(_playerCount, 0)),
       _fromPositions = List<int>.filled(_playerCount, 0),
       _progress = List<double>.filled(_playerCount, 1);

  static const int _playerCount = 4;
  static const List<ui.Offset> _coords = <ui.Offset>[
    ui.Offset(0, 0),
    ui.Offset(1, 0),
    ui.Offset(2, 0),
    ui.Offset(3, 0),
    ui.Offset(4, 0),
    ui.Offset(4, 1),
    ui.Offset(4, 2),
    ui.Offset(4, 3),
    ui.Offset(4, 4),
    ui.Offset(3, 4),
    ui.Offset(2, 4),
    ui.Offset(1, 4),
    ui.Offset(0, 4),
    ui.Offset(0, 3),
    ui.Offset(0, 2),
    ui.Offset(0, 1),
  ];
  static const List<ui.Color> _playerColors = <ui.Color>[
    ui.Color(0xFF4F7CFF),
    ui.Color(0xFFFF5E7A),
    ui.Color(0xFFFFB83D),
    ui.Color(0xFF36C991),
  ];

  final List<ui.Color> _tileColors;
  final List<int> _targetPositions;
  final List<int> _fromPositions;
  final List<double> _progress;
  double _elapsed = 0;
  int? _roll;

  /// Updates logical positions without moving rules into the renderer.
  void updatePositions(Iterable<int> positions) {
    final next = positions.take(_playerCount).toList(growable: false);
    for (var index = 0; index < _playerCount; index++) {
      final value = index < next.length ? next[index] : 0;
      if (_targetPositions[index] == value) continue;
      _fromPositions[index] = _targetPositions[index];
      _targetPositions[index] = value.clamp(0, _coords.length - 1).toInt();
      _progress[index] = 0;
    }
  }

  void updateRoll(int? roll) {
    _roll = roll;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    for (var index = 0; index < _progress.length; index++) {
      _progress[index] = math.min(1, _progress[index] + dt / .24);
    }
  }

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    if (size.x <= 0 || size.y <= 0) return;

    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, size.x, size.y),
      ui.Paint()..color = const ui.Color(0xFF0D1430),
    );

    final scale = math.min(size.x, size.y) / 430;
    canvas.save();
    canvas.translate(size.x / 2, size.y / 2);
    canvas.scale(scale, scale);
    _drawDiorama(canvas);
    canvas.restore();
  }

  void _drawDiorama(ui.Canvas canvas) {
    final tileIndices = List<int>.generate(_coords.length, (index) => index)
      ..sort((a, b) => _depth(_coords[a]).compareTo(_depth(_coords[b])));

    final boardShadow = ui.Paint()..color = const ui.Color(0x66000000);
    canvas.drawOval(
      ui.Rect.fromCenter(
        center: const ui.Offset(0, 8),
        width: 410,
        height: 245,
      ),
      boardShadow,
    );

    for (final index in tileIndices) {
      final center = _iso(_coords[index]);
      final shadow = _diamond(center + const ui.Offset(0, 9), 35, 19);
      canvas.drawPath(shadow, ui.Paint()..color = const ui.Color(0x55000000));
    }

    for (final index in tileIndices) {
      final center = _iso(_coords[index]);
      final top = _diamond(center, 35, 19);
      final side = _sideFace(center, 35, 19, 9);
      canvas.drawPath(
        side,
        ui.Paint()
          ..color = _shade(_tileColors[index], .62)
          ..style = ui.PaintingStyle.fill,
      );
      canvas.drawPath(
        top,
        ui.Paint()
          ..color = _tileColors[index]
          ..style = ui.PaintingStyle.fill,
      );
      canvas.drawPath(
        top,
        ui.Paint()
          ..color = const ui.Color(0x66FFFFFF)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      _drawTileMarker(canvas, center, index);
    }

    _drawCenterPodium(canvas);

    final players = List<int>.generate(_playerCount, (index) => index)
      ..sort((a, b) => _visualPosition(a).dy.compareTo(_visualPosition(b).dy));
    for (final index in players) {
      _drawCharacter(canvas, index);
    }
  }

  void _drawCenterPodium(ui.Canvas canvas) {
    final center = const ui.Offset(0, 0);
    final shadow = _diamond(center + const ui.Offset(0, 11), 92, 49);
    canvas.drawPath(shadow, ui.Paint()..color = const ui.Color(0x55000000));
    final side = _sideFace(center, 92, 49, 10);
    canvas.drawPath(side, ui.Paint()..color = const ui.Color(0xFF202A56));
    final top = _diamond(center, 92, 49);
    canvas.drawPath(top, ui.Paint()..color = const ui.Color(0xFF313E78));
    canvas.drawPath(
      top,
      ui.Paint()
        ..color = const ui.Color(0x66FFFFFF)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    _drawText(
      canvas,
      'CASILLA',
      center + const ui.Offset(0, -5),
      13,
      const ui.Color(0xFFFFFFFF),
    );
    _drawText(
      canvas,
      'CAOS',
      center + const ui.Offset(0, 12),
      14,
      const ui.Color(0xFFFFD166),
    );
    if (_roll != null) {
      _drawText(
        canvas,
        'DADO $_roll',
        center + const ui.Offset(0, 28),
        8,
        const ui.Color(0xB3FFFFFF),
      );
    }
  }

  void _drawTileMarker(ui.Canvas canvas, ui.Offset center, int index) {
    final marker = ui.Paint()..color = const ui.Color(0x99FFFFFF);
    if (index == 0) {
      canvas.drawCircle(center + const ui.Offset(0, -1), 7, marker);
    } else if (index % 5 == 0) {
      canvas.drawRect(
        ui.Rect.fromCenter(
          center: center + const ui.Offset(0, -1),
          width: 11,
          height: 8,
        ),
        marker,
      );
    } else if (index % 3 == 0) {
      canvas.drawCircle(center + const ui.Offset(0, -1), 4, marker);
    }
  }

  void _drawCharacter(ui.Canvas canvas, int index) {
    final position = _visualPosition(index);
    final jump = math.sin(_progress[index] * math.pi) * 13;
    final bob = math.sin(_elapsed * 4 + index) * 1.5;
    final base = position + ui.Offset(0, -jump + bob);
    final color = _playerColors[index];

    canvas.drawOval(
      ui.Rect.fromCenter(
        center: position + const ui.Offset(0, 12),
        width: 30,
        height: 9,
      ),
      ui.Paint()..color = const ui.Color(0x88000000),
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromCenter(
          center: base + const ui.Offset(0, -3),
          width: 22,
          height: 25,
        ),
        const ui.Radius.circular(8),
      ),
      ui.Paint()..color = _shade(color, .78),
    );
    canvas.drawCircle(
      base + const ui.Offset(0, -20),
      10,
      ui.Paint()..color = color,
    );
    canvas.drawCircle(
      base + const ui.Offset(-3, -22),
      2,
      ui.Paint()..color = const ui.Color(0xDDFFFFFF),
    );
    canvas.drawArc(
      ui.Rect.fromCenter(
        center: base + const ui.Offset(0, -27),
        width: 18,
        height: 9,
      ),
      math.pi,
      math.pi,
      true,
      ui.Paint()..color = const ui.Color(0xFFEDE7F6),
    );
    canvas.drawCircle(
      base + const ui.Offset(0, 11),
      3,
      ui.Paint()..color = const ui.Color(0xCCFFFFFF),
    );
  }

  ui.Offset _visualPosition(int index) {
    final from = _iso(_coords[_fromPositions[index]]);
    final to = _iso(_coords[_targetPositions[index]]);
    return ui.Offset.lerp(
      from,
      to,
      Curves.easeOutBack.transform(_progress[index]),
    )!;
  }

  ui.Offset _iso(ui.Offset grid) {
    final x = grid.dx - 2;
    final y = grid.dy - 2;
    return ui.Offset((x - y) * 48, (x + y) * 26);
  }

  double _depth(ui.Offset grid) => grid.dx + grid.dy;

  ui.Path _diamond(ui.Offset center, double halfWidth, double halfHeight) {
    return ui.Path()
      ..moveTo(center.dx, center.dy - halfHeight)
      ..lineTo(center.dx + halfWidth, center.dy)
      ..lineTo(center.dx, center.dy + halfHeight)
      ..lineTo(center.dx - halfWidth, center.dy)
      ..close();
  }

  ui.Path _sideFace(
    ui.Offset center,
    double halfWidth,
    double halfHeight,
    double elevation,
  ) {
    return ui.Path()
      ..moveTo(center.dx - halfWidth, center.dy)
      ..lineTo(center.dx, center.dy + halfHeight)
      ..lineTo(center.dx, center.dy + halfHeight + elevation)
      ..lineTo(center.dx - halfWidth, center.dy + elevation)
      ..close()
      ..moveTo(center.dx, center.dy + halfHeight)
      ..lineTo(center.dx + halfWidth, center.dy)
      ..lineTo(center.dx + halfWidth, center.dy + elevation)
      ..lineTo(center.dx, center.dy + halfHeight + elevation)
      ..close();
  }

  ui.Color _shade(ui.Color color, double factor) {
    return ui.Color.fromARGB(
      (color.a * 255).round().clamp(0, 255).toInt(),
      (color.r * 255 * factor).round().clamp(0, 255).toInt(),
      (color.g * 255 * factor).round().clamp(0, 255).toInt(),
      (color.b * 255 * factor).round().clamp(0, 255).toInt(),
    );
  }

  void _drawText(
    ui.Canvas canvas,
    String text,
    ui.Offset center,
    double fontSize,
    ui.Color color,
  ) {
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
}
