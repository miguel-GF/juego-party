import 'package:casilla_caos/main.dart';
import 'package:casilla_caos/src/observability/startup_metrics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('dado y resolución conservan su composición visual', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      CasillaCaosApp(startupMetrics: StartupMetrics.start()),
    );
    await tester.pump();
    await tester.tap(find.text('Jugar partida local'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final rollButton = find.text('Lanzar');
    await tester.ensureVisible(rollButton);
    await tester.tap(rollButton);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('board-stage')),
    );
    await tester.pump();

    await expectLater(
      find.byKey(const ValueKey<String>('board-stage')),
      matchesGoldenFile('goldens/match_animated_dice.png'),
    );

    for (var frame = 0; frame < 8; frame++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    final buyButton = find.byKey(const ValueKey<String>('property-buy'));
    await tester.ensureVisible(buyButton);
    await tester.tap(buyButton);
    await tester.pump(const Duration(milliseconds: 180));
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('board-stage')),
    );
    await tester.pump();

    await expectLater(
      find.byKey(const ValueKey<String>('board-stage')),
      matchesGoldenFile('goldens/match_resolution_feedback.png'),
    );
  });
}
