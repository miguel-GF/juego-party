// ignore_for_file: prefer_interpolation_to_compose_strings
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: unnecessary_underscores

import 'package:casilla_caos_core/casilla_caos_core.dart';
import 'package:casilla_caos_domain/game_domain.dart';
import 'package:flutter/material.dart';

import 'src/observability/startup_metrics.dart';
import 'src/presentation/greybox_match.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final startupMetrics = StartupMetrics.start();
  runApp(CasillaCaosApp(startupMetrics: startupMetrics));
}

class CasillaCaosApp extends StatelessWidget {
  const CasillaCaosApp({required this.startupMetrics, super.key});

  final StartupMetrics startupMetrics;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Casilla Caos',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C63FF),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF10152C),
        splashFactory: NoSplash.splashFactory,
        useMaterial3: true,
      ),
      home: HomePage(
        startupMetrics: startupMetrics,
        simulatorFactory: LocalMatchSimulatorFactory(),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({
    required this.startupMetrics,
    required this.simulatorFactory,
    super.key,
  });

  final StartupMetrics startupMetrics;
  final MatchSimulatorFactory simulatorFactory;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String? _practiceSummary;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final elapsed = widget.startupMetrics.markHomeInteractive();
      debugPrint('home_interactive_ms=' + elapsed.inMilliseconds.toString());
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 32),
          children: <Widget>[
            const Icon(Icons.public, color: Color(0xFFFFD166), size: 70),
            const SizedBox(height: 14),
            Text(
              'CASILLA CAOS',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Explora. Compite. Cuenta tu historia.',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 36),
            Card(
              color: Colors.white.withValues(alpha: .08),
              child: const Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'Fiesta de viajes local: cuatro rondas, destinos, equipos, minijuegos y postales. Elige una parada, juega y completa tu álbum.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, height: 1.35),
                ),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const GreyboxMatchPage(),
                ),
              ),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Jugar partida local'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _runPractice,
              icon: const Icon(Icons.analytics_outlined),
              label: const Text('Ver simulacion tecnica'),
            ),
            if (_practiceSummary != null) ...<Widget>[
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(_practiceSummary!),
                ),
              ),
            ],
            const SizedBox(height: 26),
            Text(
              'Fase 1 • Fiesta de viajes local',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelMedium?.copyWith(
                color: Colors.white38,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _runPractice() {
    final simulator = widget.simulatorFactory.create(
      matchId: 'practice-debug',
      seed: DateTime.now().millisecondsSinceEpoch,
    );
    final snapshot = simulator.runToCompletion();
    setState(() {
      _practiceSummary =
          'Simulacion completada: ' +
          snapshot.roundNumber.toString() +
          ' rondas, ' +
          snapshot.players.length.toString() +
          ' jugadores. Ganador: ' +
          (snapshot.result?.winner.playerId ?? 'pendiente');
    });
  }
}
