import 'dart:math' as math;
import 'dart:ui' as ui;

/// Replaceable character renderer. The beta uses primitives; a sprite/atlas
/// implementation can satisfy the same contract when skins arrive.
abstract interface class CharacterVisualRenderer {
  void render(
    ui.Canvas canvas, {
    required ui.Offset position,
    required ui.Color color,
    required String skinId,
    required double elapsed,
    required double jumpProgress,
  });
}

class PrimitiveCharacterVisualRenderer implements CharacterVisualRenderer {
  const PrimitiveCharacterVisualRenderer();

  @override
  void render(
    ui.Canvas canvas, {
    required ui.Offset position,
    required ui.Color color,
    required String skinId,
    required double elapsed,
    required double jumpProgress,
  }) {
    final jump = math.sin(jumpProgress * math.pi) * 13;
    final bob = math.sin(elapsed * 4) * 1.5;
    final base = position + ui.Offset(0, -jump + bob);
    final accent = _accentForSkin(skinId);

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
      ui.Paint()..color = accent,
    );
    canvas.drawCircle(
      base + const ui.Offset(0, 11),
      3,
      ui.Paint()..color = const ui.Color(0xCCFFFFFF),
    );
  }

  ui.Color _accentForSkin(String skinId) {
    return switch (skinId) {
      'neon' => const ui.Color(0xFF7CFFEA),
      'sunset' => const ui.Color(0xFFFF9A62),
      _ => const ui.Color(0xFFEDE7F6),
    };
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
