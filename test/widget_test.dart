import 'package:casilla_caos/main.dart';
import 'package:flutter/widgets.dart';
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
    await tester.pumpAndSettle();

    expect(find.text('Partida local'), findsOneWidget);
    expect(find.textContaining('Ronda 1'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Lanzar'),
      600,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Lanzar'), findsOneWidget);
  });
}
