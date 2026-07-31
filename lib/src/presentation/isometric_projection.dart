import 'dart:ui' as ui;

/// Pure coordinate conversion for the fixed-camera diorama.
///
/// Keeping this separate makes board layouts and camera tuning testable
/// without booting Flutter or Flame.
class IsometricProjection {
  const IsometricProjection({
    this.origin = const ui.Offset(2, 2),
    this.stepX = 48,
    this.stepY = 26,
  });

  final ui.Offset origin;
  final double stepX;
  final double stepY;

  ui.Offset project(ui.Offset grid) {
    final x = grid.dx - origin.dx;
    final y = grid.dy - origin.dy;
    return ui.Offset((x - y) * stepX, (x + y) * stepY);
  }

  double depth(ui.Offset grid) => grid.dx + grid.dy;

  ui.Path diamond(
    ui.Offset center, {
    required double halfWidth,
    required double halfHeight,
  }) {
    return ui.Path()
      ..moveTo(center.dx, center.dy - halfHeight)
      ..lineTo(center.dx + halfWidth, center.dy)
      ..lineTo(center.dx, center.dy + halfHeight)
      ..lineTo(center.dx - halfWidth, center.dy)
      ..close();
  }

  ui.Path sideFace(
    ui.Offset center, {
    required double halfWidth,
    required double halfHeight,
    required double elevation,
  }) {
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
}
