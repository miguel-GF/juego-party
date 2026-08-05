import 'package:casilla_caos/main.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:casilla_caos/src/observability/startup_metrics.dart';

void main() {
  testWidgets('muestra la pantalla de inicio interactiva', (tester) async {
    await tester.pumpWidget(
      CasillaCaosApp(startupMetrics: StartupMetrics.start()),
    );
    await tester.pump();

    expect(find.text('CASILLA CAOS'), findsOneWidget);
    expect(find.text('Jugar partida local'), findsOneWidget);
    expect(find.text('Ver simulacion tecnica'), findsOneWidget);
  });

  testWidgets('abre la partida local greybox', (tester) async {
    await tester.pumpWidget(
      CasillaCaosApp(startupMetrics: StartupMetrics.start()),
    );
    await tester.pump();
    await tester.tap(find.text('Jugar partida local'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Partida local'), findsOneWidget);
    expect(find.textContaining('Ronda 1'), findsOneWidget);
    expect(
      find.byWidgetPredicate((widget) => widget is GameWidget),
      findsOneWidget,
    );
  });

  testWidgets('permite elegir cámara e inspeccionar participantes', (
    tester,
  ) async {
    await tester.pumpWidget(
      CasillaCaosApp(startupMetrics: StartupMetrics.start()),
    );
    await tester.pump();
    await tester.tap(find.text('Jugar partida local'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.byKey(const ValueKey<String>('camera-mode-menu')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Cámara dinámica'), findsOneWidget);
    expect(find.text('Vista general'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<String>('camera-overview-option')),
    );
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.byKey(const ValueKey<String>('audio-toggle')));
    await tester.pump();
    expect(find.byTooltip('Activar audio'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('audio-toggle')));
    await tester.pump();
    expect(find.byTooltip('Silenciar audio'), findsOneWidget);

    final playerCard = find.byKey(
      const ValueKey<String>('player-card-player-1'),
    );
    await tester.ensureVisible(playerCard);
    await tester.tap(playerCard);
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.byKey(const ValueKey<String>('player-inspector-player-1')),
      findsOneWidget,
    );
    expect(find.text('MI PARTIDA'), findsOneWidget);
    expect(find.textContaining('Patrimonio estimado'), findsOneWidget);
  });

  testWidgets('muestra la información propia durante el turno de un rival', (
    tester,
  ) async {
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
    expect(find.byKey(const ValueKey<String>('animated-dice')), findsOneWidget);
    for (var frame = 0; frame < 8; frame++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    final propertyPass = find.byKey(const ValueKey<String>('property-pass'));
    final marketCoins = find.byKey(const ValueKey<String>('market-coins'));
    final sabotageTarget = find.byKey(
      const ValueKey<String>('sabotage-player-2'),
    );
    if (propertyPass.evaluate().isNotEmpty) {
      await tester.ensureVisible(propertyPass);
      await tester.tap(propertyPass);
    } else if (marketCoins.evaluate().isNotEmpty) {
      await tester.ensureVisible(marketCoins);
      await tester.tap(marketCoins);
    } else if (sabotageTarget.evaluate().isNotEmpty) {
      await tester.ensureVisible(sabotageTarget);
      await tester.tap(sabotageTarget);
    }
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byKey(const ValueKey<String>('resolution-feedback')),
      findsOneWidget,
    );
    for (var frame = 0; frame < 14; frame++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    expect(
      find.byKey(const ValueKey<String>('player-inspector-player-1')),
      findsOneWidget,
    );
    expect(find.text('MI PARTIDA'), findsOneWidget);
    expect(find.text('JUGADOR 2'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
