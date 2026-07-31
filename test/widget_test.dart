import 'package:casilla_caos/main.dart';
import 'package:flame/game.dart';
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
}
