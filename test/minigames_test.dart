import 'package:casilla_caos/src/presentation/minigame_arenas.dart';
import 'package:casilla_caos/src/presentation/minigames.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('el orden sembrado incluye los tres minijuegos sin repeticiones', () {
    final first = seededMinigameOrder(20260729);
    final repeated = seededMinigameOrder(20260729);

    expect(first, repeated);
    expect(first.length, MinigameId.values.length);
    expect(first.toSet(), MinigameId.values.toSet());
  });

  test('cada ronda activa un minijuego y no repite el anterior', () {
    final order = seededMinigameOrder(20260729);
    final rounds = [
      for (var round = 1; round <= 6; round++) minigameForRound(order, round),
    ];

    expect(rounds, hasLength(6));
    for (var index = 1; index < rounds.length; index++) {
      expect(rounds[index], isNot(rounds[index - 1]));
    }
  });

  test('las puntuaciones se normalizan al intervalo de 0 a 100', () {
    expect(normalizeMinigameScore(MinigameId.coinHunt, 7), 35);
    expect(normalizeMinigameScore(MinigameId.coinHunt, -2), 0);
    expect(normalizeMinigameScore(MinigameId.coinHunt, 30), 100);
    expect(normalizeMinigameScore(MinigameId.perfectBrake, 73), 73);
    expect(normalizeMinigameScore(MinigameId.flashMemory, 120), 100);
  });

  testWidgets('Caza Monedas registra una sola entrada por toque', (
    tester,
  ) async {
    var inputs = 0;
    var cues = 0;
    int? score;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 390,
            height: 500,
            child: CoinHuntArena(
              seed: 44,
              onScoreChanged: (value) => score = value,
              onInput: (_, _) => inputs++,
              onCue: (_) => cues++,
            ),
          ),
        ),
      ),
    );

    final activeTarget = find
        .byWidgetPredicate(
          (widget) => widget is GestureDetector && widget.onTap != null,
        )
        .first;
    await tester.tap(activeTarget);
    await tester.pump(const Duration(milliseconds: 160));

    expect(inputs, 1);
    expect(cues, 1);
    expect(score, isNotNull);
  });

  testWidgets('Freno Perfecto finaliza despues de cinco intentos', (
    tester,
  ) async {
    var finished = false;
    var inputCount = 0;
    int score = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 390,
            height: 500,
            child: PerfectBrakeArena(
              seed: 99,
              onScoreChanged: (value) => score = value,
              onInput: (_, _) => inputCount++,
              onCue: (_) {},
              onFinished: () => finished = true,
            ),
          ),
        ),
      ),
    );

    for (var round = 0; round < 5; round++) {
      await tester.pump(const Duration(milliseconds: 230));
      await tester.tap(find.byKey(const ValueKey<String>('brake-button')));
      await tester.pump(const Duration(milliseconds: 760));
    }

    expect(inputCount, 5);
    expect(score, inInclusiveRange(0, 100));
    expect(finished, isTrue);
  });

  testWidgets('Memoria Relampago presenta una cuadricula de nueve celdas', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 390,
            height: 500,
            child: FlashMemoryArena(
              seed: 123,
              onScoreChanged: (_) {},
              onInput: (_, _) {},
              onCue: (_) {},
              onFinished: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byKey(const ValueKey<String>('flash-memory-arena')), findsOne);
    for (var index = 0; index < 9; index++) {
      expect(find.byKey(ValueKey<String>('memory-cell-$index')), findsOne);
    }
  });
}
