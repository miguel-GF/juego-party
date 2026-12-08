import 'package:casilla_caos/main.dart';
import 'package:casilla_caos/src/observability/startup_metrics.dart';
import 'package:casilla_caos/src/presentation/travel_game_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('los equipos temporales conservan sus roles', () {
    const assignment = TravelTeamAssignment(
      teamByPlayer: <String, int>{
        'player-1': 0,
        'player-2': 1,
        'player-3': 0,
        'player-4': 1,
      },
      soloPlayerId: null,
    );

    expect(assignment.teamOf('player-1'), 0);
    expect(assignment.teamOf('player-4'), 1);
    expect(assignment.soloPlayerId, isNull);
  });

  test('una postal transporta destino, ronda y recompensa', () {
    const destination = TravelDestination(
      id: 'test-destination',
      name: 'Destino de prueba',
      subtitle: 'Una parada breve.',
      memoryName: 'Recuerdo de prueba',
      icon: Icons.camera_alt,
      accent: Color(0xFFFFD166),
      boardPosition: 2,
      eventLine: 'Evento de prueba.',
    );
    const postcard = PostcardMoment(
      round: 2,
      destination: destination,
      caption: 'Todos salieron en la foto.',
      sticker: Icons.groups,
      score: 3,
    );

    expect(postcard.round, 2);
    expect(postcard.destination.id, 'test-destination');
    expect(postcard.score, 3);
  });

  testWidgets('la nueva partida comienza con dos destinos claros', (
    tester,
  ) async {
    await tester.pumpWidget(
      CasillaCaosApp(startupMetrics: StartupMetrics.start()),
    );
    await tester.pump();
    await tester.tap(find.text('Jugar partida local'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('ELIGE TU SIGUIENTE PARADA'), findsOneWidget);
    expect(find.text('Mercado de la Luz'), findsOneWidget);
    expect(find.text('Playa Solar'), findsOneWidget);
    expect(find.text('TODOS CONTRA TODOS'), findsOneWidget);
    expect(find.text('Lanzar'), findsOneWidget);
  });

  testWidgets('al confirmar destino aparece una transición de viaje única', (
    tester,
  ) async {
    await tester.pumpWidget(
      CasillaCaosApp(startupMetrics: StartupMetrics.start()),
    );
    await tester.pump();
    await tester.tap(find.text('Jugar partida local'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.ensureVisible(find.text('Lanzar'));
    await tester.tap(find.text('Lanzar'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byKey(const ValueKey<String>('animated-dice')), findsOneWidget);
    expect(find.text('Todos avanzan hacia su destino...'), findsNothing);

    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Fiesta de minijuegos'), findsOneWidget);
  });
}
