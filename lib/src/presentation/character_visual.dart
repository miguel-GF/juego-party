import 'dart:math' as math;
import 'dart:ui' as ui;

import 'board_visual_model.dart';

/// Replaceable character renderer. The beta uses primitives; a sprite/atlas
/// implementation can satisfy the same contract when skins arrive.
abstract interface class CharacterVisualRenderer {
  void render(
    ui.Canvas canvas, {
    required ui.Offset position,
    required ui.Color color,
    required String characterId,
    required String skinId,
    required BoardAvatarReaction reaction,
    required double elapsed,
    required double jumpProgress,
    required bool isActive,
  });
}

class PrimitiveCharacterVisualRenderer implements CharacterVisualRenderer {
  const PrimitiveCharacterVisualRenderer();

  @override
  void render(
    ui.Canvas canvas, {
    required ui.Offset position,
    required ui.Color color,
    required String characterId,
    required String skinId,
    required BoardAvatarReaction reaction,
    required double elapsed,
    required double jumpProgress,
    required bool isActive,
  }) {
    final jump = math.sin(jumpProgress * math.pi) * 13;
    final bob = math.sin(elapsed * 4) * 1.5;
    final base = position + ui.Offset(0, -jump + bob);
    final accent = _accentForSkin(skinId);

    canvas.save();
    canvas.translate(position.dx, position.dy);
    final characterScale = isActive ? 1.1 : 1.0;
    canvas.scale(characterScale, characterScale);
    canvas.translate(-position.dx, -position.dy);

    if (skinId == 'neon') {
      canvas.drawCircle(
        base + const ui.Offset(0, -11),
        18,
        ui.Paint()..color = accent.withValues(alpha: .14),
      );
    }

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
    _drawCharacterIdentity(canvas, base, characterId, accent);
    _drawSkinDetail(canvas, base, skinId, accent);
    _drawReaction(canvas, base, reaction, elapsed);
    canvas.restore();
  }

  void _drawReaction(
    ui.Canvas canvas,
    ui.Offset base,
    BoardAvatarReaction reaction,
    double elapsed,
  ) {
    switch (reaction) {
      case BoardAvatarReaction.idle:
        break;
      case BoardAvatarReaction.happy:
        canvas.drawArc(
          ui.Rect.fromCenter(
            center: base + const ui.Offset(1, -18),
            width: 9,
            height: 6,
          ),
          0,
          math.pi,
          false,
          ui.Paint()
            ..color = const ui.Color(0xFF10152C)
            ..style = ui.PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
        for (var index = 0; index < 3; index++) {
          final angle = elapsed * 2.5 + index * math.pi * 2 / 3;
          canvas.drawCircle(
            base + ui.Offset(math.cos(angle) * 17, -20 + math.sin(angle) * 13),
            2,
            ui.Paint()..color = const ui.Color(0xFFFFD166),
          );
        }
      case BoardAvatarReaction.upset:
        canvas.drawLine(
          base + const ui.Offset(-7, -26),
          base + const ui.Offset(-1, -23),
          ui.Paint()
            ..color = const ui.Color(0xFF10152C)
            ..strokeWidth = 1.8,
        );
        canvas.drawCircle(
          base + const ui.Offset(15, -34),
          6,
          ui.Paint()..color = const ui.Color(0xFFE55B44),
        );
        _drawText(canvas, '!', base + const ui.Offset(15, -34));
      case BoardAvatarReaction.shocked:
        canvas.drawCircle(
          base + const ui.Offset(3, -22),
          3.2,
          ui.Paint()..color = const ui.Color(0xFFFFFFFF),
        );
        canvas.drawCircle(
          base + const ui.Offset(3, -22),
          1.4,
          ui.Paint()..color = const ui.Color(0xFF10152C),
        );
      case BoardAvatarReaction.protected:
        canvas.drawCircle(
          base + const ui.Offset(0, -10),
          20 + math.sin(elapsed * 5) * 1.5,
          ui.Paint()
            ..color = const ui.Color(0xFF7CFFEA).withValues(alpha: .7)
            ..style = ui.PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
    }
  }

  void _drawText(ui.Canvas canvas, String value, ui.Offset center) {
    final painter =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(textAlign: ui.TextAlign.center, fontSize: 9),
          )
          ..pushStyle(
            ui.TextStyle(
              color: const ui.Color(0xFFFFFFFF),
              fontWeight: ui.FontWeight.bold,
            ),
          )
          ..addText(value);
    final paragraph = painter.build()
      ..layout(const ui.ParagraphConstraints(width: 12));
    canvas.drawParagraph(paragraph, center - const ui.Offset(6, 6));
  }

  void _drawCharacterIdentity(
    ui.Canvas canvas,
    ui.Offset base,
    String characterId,
    ui.Color accent,
  ) {
    switch (characterId) {
      case 'volt':
        final bolt = ui.Path()
          ..moveTo(base.dx + 4, base.dy - 32)
          ..lineTo(base.dx - 2, base.dy - 24)
          ..lineTo(base.dx + 3, base.dy - 24)
          ..lineTo(base.dx - 4, base.dy - 15)
          ..lineTo(base.dx + 7, base.dy - 26)
          ..lineTo(base.dx + 2, base.dy - 26)
          ..close();
        canvas.drawPath(bolt, ui.Paint()..color = accent);
      case 'bot':
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(
            ui.Rect.fromCenter(
              center: base + const ui.Offset(0, -20),
              width: 17,
              height: 12,
            ),
            const ui.Radius.circular(4),
          ),
          ui.Paint()
            ..color = const ui.Color(0xCC10152C)
            ..style = ui.PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        canvas.drawLine(
          base + const ui.Offset(0, -31),
          base + const ui.Offset(0, -36),
          ui.Paint()
            ..color = accent
            ..strokeWidth = 2,
        );
        canvas.drawCircle(
          base + const ui.Offset(0, -37),
          2.5,
          ui.Paint()..color = accent,
        );
      case 'místico':
        final hood = ui.Path()
          ..moveTo(base.dx, base.dy - 35)
          ..lineTo(base.dx - 13, base.dy - 18)
          ..lineTo(base.dx + 13, base.dy - 18)
          ..close();
        canvas.drawPath(
          hood,
          ui.Paint()
            ..color = accent.withValues(alpha: .82)
            ..style = ui.PaintingStyle.stroke
            ..strokeWidth = 3,
        );
      case 'cometa':
        canvas.drawArc(
          ui.Rect.fromCenter(
            center: base + const ui.Offset(0, -25),
            width: 25,
            height: 15,
          ),
          math.pi * 1.08,
          math.pi * .84,
          false,
          ui.Paint()
            ..color = accent
            ..style = ui.PaintingStyle.stroke
            ..strokeWidth = 3,
        );
      default:
        break;
    }
  }

  void _drawSkinDetail(
    ui.Canvas canvas,
    ui.Offset base,
    String skinId,
    ui.Color accent,
  ) {
    switch (skinId) {
      case 'neon':
        canvas.drawLine(
          base + const ui.Offset(-8, -7),
          base + const ui.Offset(8, -7),
          ui.Paint()
            ..color = accent
            ..strokeWidth = 2.5,
        );
      case 'sunset':
        final scarf = ui.Path()
          ..moveTo(base.dx + 7, base.dy - 13)
          ..quadraticBezierTo(
            base.dx + 18,
            base.dy - 8,
            base.dx + 15,
            base.dy + 3,
          )
          ..lineTo(base.dx + 9, base.dy - 1)
          ..close();
        canvas.drawPath(scarf, ui.Paint()..color = accent);
      default:
        break;
    }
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
