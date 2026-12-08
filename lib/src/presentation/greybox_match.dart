// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'board_visual_model.dart';
import 'casilla_caos_board_game.dart';
import 'game_audio.dart';
import 'minigame_arenas.dart';
import 'minigames.dart';
import 'travel_game_models.dart';

class GreyboxMatchPage extends StatefulWidget {
  const GreyboxMatchPage({super.key});

  @override
  State<GreyboxMatchPage> createState() => _GreyboxMatchPageState();
}

enum _Phase {
  destinationChoice,
  rolling,
  moving,
  resolving,
  minigameIntro,
  minigame,
  minigameResults,
  postcard,
  results,
}

enum _FeedbackTone { positive, negative, warning, neutral }

class _TurnFeedback {
  const _TurnFeedback({
    required this.sequence,
    required this.title,
    required this.detail,
    required this.tone,
    this.amount,
  });

  final int sequence;
  final String title;
  final String detail;
  final _FeedbackTone tone;
  final int? amount;
}

class _Player {
  _Player(
    this.id,
    this.name,
    this.color,
    this.human, {
    required this.characterId,
    required this.skinId,
  });

  final String id;
  final String name;
  final Color color;
  final bool human;
  final String characterId;
  final String skinId;
  int position = 0;
  int memoryPoints = 0;
  int miniPoints = 0;
  int team = 0;
  String? destinationId;
  final Set<String> memories = <String>{};
  BoardAvatarReaction reaction = BoardAvatarReaction.idle;

  int get totalScore => memoryPoints + miniPoints;
}

class _GreyboxMatchPageState extends State<GreyboxMatchPage>
    with WidgetsBindingObserver {
  static const int _totalRounds = 4;
  static const int _seed = 20260810;
  static const List<Color> _playerColors = <Color>[
    Color(0xFF4F7CFF),
    Color(0xFFFF5E7A),
    Color(0xFFFFB83D),
    Color(0xFF36C991),
  ];

  static const List<TravelDestination> _destinations = <TravelDestination>[
    TravelDestination(
      id: 'mercado-luz',
      name: 'Mercado de la Luz',
      subtitle: 'Sabores, puestos y una foto imposible.',
      memoryName: 'Sabor de Barrio',
      icon: Icons.storefront_rounded,
      accent: Color(0xFFFFB83D),
      boardPosition: 2,
      eventLine: '¡El mercado se llena! Todos reciben una pose extra.',
    ),
    TravelDestination(
      id: 'playa-solar',
      name: 'Playa Solar',
      subtitle: 'Arena, sol y carreras hasta el muelle.',
      memoryName: 'Atardecer Dorado',
      icon: Icons.wb_sunny_rounded,
      accent: Color(0xFFFFD166),
      boardPosition: 6,
      eventLine: '¡Marea alta! El último jugador avanza una casilla.',
    ),
    TravelDestination(
      id: 'barrio-mural',
      name: 'Barrio de los Murales',
      subtitle: 'Colores enormes y secretos en cada esquina.',
      memoryName: 'Color Inesperado',
      icon: Icons.brush_rounded,
      accent: Color(0xFFB98CFF),
      boardPosition: 10,
      eventLine:
          '¡El mural cambia! El líder obtiene una pista, no una ventaja.',
    ),
    TravelDestination(
      id: 'feria-nubes',
      name: 'Feria de las Nubes',
      subtitle: 'Juegos, luces y una vuelta que nadie planeó.',
      memoryName: 'Vuelta de Feria',
      icon: Icons.celebration_rounded,
      accent: Color(0xFF54E1FF),
      boardPosition: 14,
      eventLine: '¡Noche de feria! El próximo minijuego vale doble emoción.',
    ),
    TravelDestination(
      id: 'plaza-reloj',
      name: 'Plaza del Reloj',
      subtitle: 'El centro de la ciudad nunca se queda quieto.',
      memoryName: 'Hora Pico',
      icon: Icons.location_city_rounded,
      accent: Color(0xFF7CFFEA),
      boardPosition: 4,
      eventLine:
          '¡Cambio de ruta! El jugador con menos recuerdos elige primero.',
    ),
    TravelDestination(
      id: 'mirador-viento',
      name: 'Mirador del Viento',
      subtitle: 'Una vista enorme para una postal diminuta.',
      memoryName: 'Vista Completa',
      icon: Icons.landscape_rounded,
      accent: Color(0xFF8B8CFF),
      boardPosition: 12,
      eventLine: '¡Foto panorámica! Todos muestran su mejor reacción.',
    ),
  ];

  final math.Random _random = math.Random(_seed);
  late final GameAudioController _audio;
  late final List<_Player> _players = <_Player>[
    _Player(
      'player-1',
      'Tú',
      _playerColors[0],
      true,
      characterId: 'volt',
      skinId: 'default',
    ),
    _Player(
      'player-2',
      'Jugador 2',
      _playerColors[1],
      false,
      characterId: 'bot',
      skinId: 'neon',
    ),
    _Player(
      'player-3',
      'Jugador 3',
      _playerColors[2],
      false,
      characterId: 'místico',
      skinId: 'sunset',
    ),
    _Player(
      'player-4',
      'Jugador 4',
      _playerColors[3],
      false,
      characterId: 'cometa',
      skinId: 'default',
    ),
  ];

  late final BoardVisualConfig _boardVisualConfig = BoardVisualConfig(
    title: 'FIESTA',
    subtitle: 'DE VIAJES',
    tiles: <BoardVisualTile>[
      for (var index = 0; index < 16; index++)
        BoardVisualTile(
          gridPosition: BoardVisualConfig.standardPerimeter[index],
          color: _tileColor(index),
          marker: _tileMarker(index),
        ),
    ],
    path: BoardVisualConfig.standardPerimeter,
  );
  late final CasillaCaosBoardGame _boardGame = CasillaCaosBoardGame(
    config: _boardVisualConfig,
    initialSnapshot: _visualSnapshot(),
  );

  _Phase _phase = _Phase.destinationChoice;
  TravelRoundMode _roundMode = TravelRoundMode.freeForAll;
  int _round = 1;
  int _roll = 4;
  int _eventSeconds = 3;
  int _miniSeconds = 20;
  int _miniScore = 0;
  int _feedbackSequence = 0;
  int _matchSequence = 0;
  int _phaseToken = 0;
  int _selectedDestinationIndex = 0;
  int _roundScoreBefore = 0;
  bool _audioEnabled = true;
  bool _busy = false;
  String _message = 'Elige tu siguiente destino.';
  String _eventLine = '';
  String? _inspectedPlayerId;
  TravelTeamAssignment _assignment = const TravelTeamAssignment(
    teamByPlayer: <String, int>{},
    soloPlayerId: null,
  );
  late List<TravelDestination> _roundDestinations;
  final Map<String, String> _selectedDestinationByPlayer = <String, String>{};
  final Map<String, int> _rollByPlayer = <String, int>{};
  final List<MinigameInputEvent> _minigameInputs = <MinigameInputEvent>[];
  final Stopwatch _minigameStopwatch = Stopwatch();
  List<MinigameId> _minigameOrder = seededMinigameOrder(_seed);
  List<MinigameStanding> _minigameStandings = <MinigameStanding>[];
  _TurnFeedback? _feedback;
  PostcardMoment? _postcard;
  BoardSceneEffect? _sceneEffect;
  Timer? _countdownTimer;
  Timer? _miniTimer;
  Timer? _resolutionTimer;
  Timer? _postcardTimer;
  BoardCameraMode _cameraMode = BoardCameraMode.overview;

  _Player get human => _players.first;
  TravelDestination get selectedDestination =>
      _roundDestinations[_selectedDestinationIndex];
  MinigameId get activeMinigame => minigameForRound(_minigameOrder, _round);
  MinigameDefinition get activeMinigameDefinition =>
      minigameDefinitions[activeMinigame]!;
  String get modeLabel => switch (_roundMode) {
    TravelRoundMode.freeForAll => 'TODOS CONTRA TODOS',
    TravelRoundMode.twoVsTwo => '2 VS 2',
    TravelRoundMode.threeVsOne => '3 VS 1',
  };

  @override
  void initState() {
    super.initState();
    _prepareRound();
    WidgetsBinding.instance.addObserver(this);
    final bindingName = WidgetsBinding.instance.runtimeType.toString();
    _audio = GameAudioController(
      platformPlaybackEnabled: !bindingName.contains(
        'TestWidgetsFlutterBinding',
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_audio.initialize());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    unawaited(_audio.setAppActive(state == AppLifecycleState.resumed));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    _miniTimer?.cancel();
    _resolutionTimer?.cancel();
    _postcardTimer?.cancel();
    _minigameStopwatch.stop();
    unawaited(_audio.dispose());
    super.dispose();
  }

  void _prepareRound() {
    _roundMode = switch (_round) {
      2 => TravelRoundMode.twoVsTwo,
      4 => TravelRoundMode.threeVsOne,
      _ => TravelRoundMode.freeForAll,
    };
    final start = ((_round - 1) * 2) % _destinations.length;
    _roundDestinations = <TravelDestination>[
      _destinations[start],
      _destinations[(start + 1) % _destinations.length],
    ];
    _selectedDestinationIndex = 0;
    _selectedDestinationByPlayer.clear();
    _rollByPlayer.clear();
    _assignment = const TravelTeamAssignment(
      teamByPlayer: <String, int>{},
      soloPlayerId: null,
    );
    _phase = _Phase.destinationChoice;
    _message = 'Elige tu siguiente destino.';
    _eventLine = '';
    _feedback = null;
    _sceneEffect = null;
    _postcard = null;
    _busy = false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEventStage =
        _phase == _Phase.minigameIntro ||
        _phase == _Phase.minigame ||
        _phase == _Phase.minigameResults;
    return Scaffold(
      backgroundColor: const Color(0xFF10152C),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(
          _phase == _Phase.results
              ? 'Resultado del viaje'
              : isEventStage
              ? 'Fiesta de minijuegos'
              : 'Partida local',
        ),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('audio-toggle'),
            tooltip: _audioEnabled ? 'Silenciar audio' : 'Activar audio',
            onPressed: () {
              setState(() => _audioEnabled = !_audioEnabled);
              unawaited(_audio.setEnabled(_audioEnabled));
            },
            icon: Icon(
              _audioEnabled
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
            ),
          ),
          PopupMenuButton<BoardCameraMode>(
            key: const ValueKey<String>('camera-mode-menu'),
            tooltip: 'Vista del tablero',
            initialValue: _cameraMode,
            onSelected: (mode) => setState(() {
              // The travel-party slice deliberately keeps a fixed 2.5D camera.
              _cameraMode = BoardCameraMode.overview;
            }),
            icon: const Icon(Icons.grid_view_rounded),
            itemBuilder: (context) => const <PopupMenuEntry<BoardCameraMode>>[
              PopupMenuItem<BoardCameraMode>(
                key: ValueKey<String>('camera-dynamic-option'),
                value: BoardCameraMode.dynamic,
                child: Row(
                  children: <Widget>[
                    Icon(Icons.videocam_rounded),
                    SizedBox(width: 10),
                    Text('Cámara dinámica'),
                  ],
                ),
              ),
              PopupMenuItem<BoardCameraMode>(
                key: ValueKey<String>('camera-overview-option'),
                value: BoardCameraMode.overview,
                child: Row(
                  children: <Widget>[
                    Icon(Icons.grid_view_rounded),
                    SizedBox(width: 10),
                    Text('Vista general'),
                  ],
                ),
              ),
            ],
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      body: SafeArea(
        child: _phase == _Phase.results
            ? _results(theme)
            : isEventStage
            ? _eventStage(theme)
            : _phase == _Phase.postcard
            ? _postcardView(theme)
            : _match(theme),
      ),
    );
  }

  Widget _match(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 22),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Ronda $_round de $_totalRounds',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      _message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              _modePill(modeLabel),
            ],
          ),
          const SizedBox(height: 8),
          _presenterBanner(),
          const SizedBox(height: 10),
          _board(),
          const SizedBox(height: 10),
          _scoreStrip(theme),
          if (_inspectedPlayerId != null) ...<Widget>[
            const SizedBox(height: 10),
            _playerInspector(theme),
          ],
          const SizedBox(height: 10),
          _actions(theme),
        ],
      ),
    );
  }

  Widget _modePill(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFFFD166).withValues(alpha: .14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFD166)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFFFFD166),
          fontSize: 9,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _presenterBanner() {
    final (String title, String detail, IconData icon) = switch (_phase) {
      _Phase.destinationChoice => (
        '¡Siguiente parada!',
        'Elige un destino y prepara tu mejor postal.',
        Icons.record_voice_over_rounded,
      ),
      _Phase.rolling || _Phase.moving => (
        '¡Todos a bordo!',
        'El grupo viaja al mismo tiempo: nadie se queda esperando.',
        Icons.flight_takeoff_rounded,
      ),
      _Phase.resolving => (
        '¡Momento de la foto!',
        _eventLine,
        Icons.camera_alt_rounded,
      ),
      _ => ('¡La fiesta continúa!', _message, Icons.celebration_rounded),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFF252D57),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x66FFD166)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.campaign_rounded,
            color: Color(0xFFFFD166),
            size: 18,
          ),
          const SizedBox(width: 8),
          Icon(icon, color: Colors.white70, size: 17),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white60, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _board() {
    _boardGame.updateSnapshot(_visualSnapshot());
    return AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        key: const ValueKey<String>('board-stage'),
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: <Widget>[
            Positioned.fill(child: GameWidget(game: _boardGame)),
            if (_phase == _Phase.rolling)
              Positioned.fill(
                child: IgnorePointer(
                  child: _DiceRollOverlay(
                    key: const ValueKey<String>('animated-dice'),
                    value: _roll,
                    color: human.color,
                  ),
                ),
              ),
            if (_phase == _Phase.resolving && _feedback != null)
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: IgnorePointer(
                  child: _ResolutionFeedbackCard(
                    key: const ValueKey<String>('resolution-feedback'),
                    feedback: _feedback!,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  BoardVisualSnapshot _visualSnapshot() {
    return BoardVisualSnapshot(
      players: <BoardVisualPlayer>[
        for (var index = 0; index < _players.length; index++)
          BoardVisualPlayer(
            id: _players[index].id,
            position: _players[index].position,
            color: _players[index].color,
            seat: index,
            characterId: _players[index].characterId,
            skinId: _players[index].skinId,
            reaction: _players[index].reaction,
          ),
      ],
      roll: _phase == _Phase.rolling ? _roll : null,
      activePlayerId: human.id,
      cameraMode: BoardCameraMode.overview,
      cameraStage: _phase == _Phase.moving
          ? BoardCameraStage.moving
          : _phase == _Phase.resolving
          ? BoardCameraStage.resolving
          : BoardCameraStage.turn,
      effect: _sceneEffect,
    );
  }

  Widget _scoreStrip(ThemeData theme) {
    return SizedBox(
      height: 86,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _players.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = _players[index];
          final inspected = _inspectedPlayerId == item.id;
          return Material(
            color: item.human
                ? item.color.withValues(alpha: .22)
                : Colors.white.withValues(alpha: .08),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: inspected
                    ? Colors.white
                    : item.color.withValues(alpha: .55),
              ),
            ),
            child: InkWell(
              key: ValueKey<String>('player-card-${item.id}'),
              borderRadius: BorderRadius.circular(14),
              onTap: () => setState(() {
                _inspectedPlayerId = inspected ? null : item.id;
              }),
              child: SizedBox(
                width: 128,
                child: Padding(
                  padding: const EdgeInsets.all(9),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          CircleAvatar(
                            radius: 13,
                            backgroundColor: item.color,
                            child: Icon(
                              _characterIcon(item.characterId),
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              item.name.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        '${item.memories.length} recuerdos  •  ${item.totalScore} pts',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                        ),
                      ),
                      if (_roundMode != TravelRoundMode.freeForAll)
                        Text(
                          item.id == _assignment.soloPlayerId
                              ? 'EQUIPO SOLO'
                              : 'EQUIPO ${item.team + 1}',
                          style: TextStyle(
                            color: item.color,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _playerInspector(ThemeData theme) {
    final inspected = _players.firstWhere(
      (item) => item.id == _inspectedPlayerId,
      orElse: () => human,
    );
    return Card(
      key: ValueKey<String>('player-inspector-${inspected.id}'),
      color: const Color(0xFF252D57),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  _characterIcon(inspected.characterId),
                  color: inspected.color,
                ),
                const SizedBox(width: 8),
                Text(
                  inspected.human ? 'MI PARTIDA' : inspected.name.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Puntuación del viaje: ${inspected.totalScore}',
              style: const TextStyle(color: Colors.white),
            ),
            Text(
              '${inspected.memories.length} recuerdos • ${inspected.miniPoints} puntos de fiesta',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            if (inspected.human)
              const Text(
                'JUGADOR 2',
                style: TextStyle(color: Colors.white54, fontSize: 11),
              ),
          ],
        ),
      ),
    );
  }

  Widget _actions(ThemeData theme) {
    if (_phase == _Phase.destinationChoice) {
      return Card(
        color: Colors.white.withValues(alpha: .1),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Text(
                'ELIGE TU SIGUIENTE PARADA',
                style: TextStyle(
                  color: Color(0xFFFFD166),
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 9),
              Row(
                children: <Widget>[
                  for (
                    var index = 0;
                    index < _roundDestinations.length;
                    index++
                  )
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: index == 0 ? 6 : 0),
                        child: _destinationCard(
                          _roundDestinations[index],
                          selected: _selectedDestinationIndex == index,
                          onTap: () => setState(() {
                            _selectedDestinationIndex = index;
                          }),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _busy ? null : _confirmDestination,
                icon: const Icon(Icons.flight_takeoff_rounded),
                label: const Text('Lanzar'),
              ),
            ],
          ),
        ),
      );
    }
    if (_phase == _Phase.rolling) {
      return _info('El dado de viaje está rodando...', Icons.casino_rounded);
    }
    if (_phase == _Phase.moving) {
      return _info('Todos avanzan hacia su destino...', Icons.directions_run);
    }
    if (_phase == _Phase.resolving) {
      return _info(_eventLine, Icons.photo_camera_rounded);
    }
    return const SizedBox.shrink();
  }

  Widget _destinationCard(
    TravelDestination destination, {
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected
          ? destination.accent.withValues(alpha: .24)
          : Colors.white.withValues(alpha: .07),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          height: 116,
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? destination.accent : Colors.white12,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(destination.icon, color: destination.accent, size: 26),
              const Spacer(),
              Text(
                destination.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                destination.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white60, fontSize: 9),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _info(String text, IconData icon) {
    return Card(
      color: Colors.white.withValues(alpha: .1),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: <Widget>[
            Icon(icon, color: const Color(0xFFFFD166)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _eventStage(ThemeData theme) {
    return Column(
      children: <Widget>[
        if (_inspectedPlayerId != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
            child: _playerInspector(theme),
          ),
        Expanded(
          child: _phase == _Phase.minigameResults
              ? _minigamePodium(theme)
              : _phase == _Phase.minigame
              ? _minigameArena(theme)
              : _eventIntro(theme),
        ),
      ],
    );
  }

  Widget _eventIntro(ThemeData theme) {
    final destination = _destinationForHuman;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Card(
          color: const Color(0xF2252D57),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: BorderSide(color: destination.accent.withValues(alpha: .8)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(destination.icon, color: destination.accent, size: 58),
                const SizedBox(height: 8),
                const Text(
                  'PARADA DE LA FIESTA',
                  style: TextStyle(
                    color: Color(0xFFFFD166),
                    fontSize: 11,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  activeMinigameDefinition.title.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${destination.name} • $modeLabel',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: destination.accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  activeMinigameDefinition.instructions,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 14),
                Text(
                  '$_eventSeconds',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 48,
                    height: .95,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Text(
                  'PREPÁRATE',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _minigameArena(ThemeData theme) {
    final definition = activeMinigameDefinition;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Card(
        key: ValueKey<String>('minigame-${definition.protocolId}'),
        color: const Color(0xFF252D57),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(definition.icon, color: definition.accent, size: 32),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          definition.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          modeLabel,
                          style: TextStyle(
                            color: definition.accent,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '$_miniSeconds s',
                    style: TextStyle(
                      color: definition.accent,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  definition.instructions,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: switch (activeMinigame) {
                  MinigameId.coinHunt => CoinHuntArena(
                    key: ValueKey<String>('coin-hunt-$_round'),
                    seed: _minigameSeed,
                    onScoreChanged: _updateMinigameScore,
                    onInput: _recordMinigameInput,
                    onCue: _playMinigameCue,
                  ),
                  MinigameId.perfectBrake => PerfectBrakeArena(
                    key: ValueKey<String>('perfect-brake-$_round'),
                    seed: _minigameSeed,
                    onScoreChanged: _updateMinigameScore,
                    onInput: _recordMinigameInput,
                    onCue: _playMinigameCue,
                    onFinished: _finishMinigame,
                  ),
                  MinigameId.flashMemory => FlashMemoryArena(
                    key: ValueKey<String>('flash-memory-$_round'),
                    seed: _minigameSeed,
                    onScoreChanged: _updateMinigameScore,
                    onInput: _recordMinigameInput,
                    onCue: _playMinigameCue,
                    onFinished: _finishMinigame,
                  ),
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Tu puntuación: ${normalizeMinigameScore(activeMinigame, _miniScore)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    _roundMode == TravelRoundMode.freeForAll
                        ? 'Cada quien por su recuerdo'
                        : 'La coordinación cuenta',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _minigamePodium(ThemeData theme) {
    final definition = activeMinigameDefinition;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Card(
        key: const ValueKey<String>('minigame-podium'),
        color: const Color(0xFF252D57),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: <Widget>[
              Icon(
                Icons.celebration_rounded,
                color: definition.accent,
                size: 54,
              ),
              const SizedBox(height: 4),
              Text(
                'RESULTADOS DE LA PARADA',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
                textAlign: TextAlign.center,
              ),
              Text(
                '$modeLabel • ${definition.title}',
                style: TextStyle(
                  color: definition.accent,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: ListView.separated(
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _minigameStandings.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 7),
                  itemBuilder: (context, index) {
                    final standing = _minigameStandings[index];
                    final participant = _players.firstWhere(
                      (item) => item.id == standing.playerId,
                    );
                    final teamText = _roundMode == TravelRoundMode.freeForAll
                        ? ''
                        : participant.id == _assignment.soloPlayerId
                        ? ' • SOLO'
                        : ' • EQUIPO ${participant.team + 1}';
                    return Container(
                      key: ValueKey<String>(
                        'minigame-standing-${standing.playerId}',
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: standing.rank == 1
                            ? participant.color.withValues(alpha: .34)
                            : Colors.white.withValues(alpha: .07),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: standing.rank == 1
                              ? definition.accent
                              : Colors.white12,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          CircleAvatar(
                            radius: 15,
                            backgroundColor: participant.color,
                            child: Text(
                              standing.rank.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              participant.name + teamText,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            '${standing.score} pts',
                            style: const TextStyle(color: Colors.white70),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '+${standing.prize}',
                            style: TextStyle(
                              color: definition.accent,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const Text(
                'Preparando la postal...',
                style: TextStyle(color: Colors.white54, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _postcardView(ThemeData theme) {
    final postcard = _postcard!;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: <Widget>[
            const Text(
              'RECUERDO DE VIAJE',
              style: TextStyle(
                color: Color(0xFFFFD166),
                fontWeight: FontWeight.w900,
                letterSpacing: 1.6,
              ),
            ),
            const SizedBox(height: 10),
            Card(
              key: const ValueKey<String>('travel-postcard'),
              clipBehavior: Clip.antiAlias,
              color: postcard.destination.accent,
              child: Container(
                constraints: const BoxConstraints(
                  maxWidth: 380,
                  minHeight: 310,
                ),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: <Color>[
                      postcard.destination.accent,
                      const Color(0xFF252D57),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      postcard.destination.icon,
                      color: Colors.white,
                      size: 68,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      postcard.destination.name,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      postcard.destination.memoryName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(postcard.sticker, color: const Color(0xFFFFD166)),
                        const SizedBox(width: 7),
                        Text(
                          postcard.caption,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '+${postcard.score} puntos de recuerdo',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              _round == _totalRounds
                  ? '¡Última postal! Preparando el álbum...'
                  : 'Guardando en tu pasaporte...',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }

  Widget _results(ThemeData theme) {
    final standings = <_Player>[..._players]
      ..sort((a, b) => b.totalScore.compareTo(a.totalScore));
    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        const Icon(
          Icons.photo_album_rounded,
          color: Color(0xFFFFD166),
          size: 70,
        ),
        const SizedBox(height: 8),
        Text(
          'ÁLBUM COMPLETADO',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'Ganó ${standings.first.name}. Cada partida deja una historia distinta.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70),
        ),
        const SizedBox(height: 22),
        for (var index = 0; index < standings.length; index++)
          Card(
            color: index == 0
                ? standings[index].color.withValues(alpha: .3)
                : Colors.white.withValues(alpha: .08),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: standings[index].color,
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              title: Text(
                '${standings[index].name}  •  #${index + 1}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              subtitle: Text(
                '${standings[index].memories.length} recuerdos • ${standings[index].miniPoints} puntos de fiesta',
                style: const TextStyle(color: Colors.white70),
              ),
              trailing: Text(
                '${standings[index].totalScore} pts',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _restart,
          icon: const Icon(Icons.replay),
          label: const Text('Jugar revancha'),
        ),
      ],
    );
  }

  void _confirmDestination() {
    if (_phase != _Phase.destinationChoice || _busy) return;
    _beginTravel();
  }

  Future<void> _beginTravel() async {
    if (_busy || !mounted) return;
    _busy = true;
    final token = ++_phaseToken;
    _roundScoreBefore = human.totalScore;
    _inspectedPlayerId = human.id;
    _selectedDestinationByPlayer[human.id] = selectedDestination.id;
    human.destinationId = selectedDestination.id;
    for (var index = 1; index < _players.length; index++) {
      final botDestination =
          _roundDestinations[(_random.nextInt(2) + index + _round) % 2];
      _selectedDestinationByPlayer[_players[index].id] = botDestination.id;
      _players[index].destinationId = botDestination.id;
    }
    _assignment = _buildAssignment();
    _rollByPlayer
      ..clear()
      ..addAll({for (final item in _players) item.id: 1 + _random.nextInt(6)});
    _roll = _rollByPlayer[human.id]!;
    _message = 'El grupo prepara las maletas...';
    _audio.play(GameSound.travelDeparture, volume: .7);
    setState(() {
      _phase = _Phase.rolling;
      _feedback = null;
      _sceneEffect = null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!_validToken(token)) return;
    setState(() {
      _phase = _Phase.moving;
      _message = 'Todos avanzan hacia su destino.';
    });
    final maxRoll = _rollByPlayer.values.reduce(math.max);
    for (var step = 0; step < maxRoll; step++) {
      await Future<void>.delayed(const Duration(milliseconds: 150));
      if (!_validToken(token)) return;
      setState(() {
        for (final item in _players) {
          if ((_rollByPlayer[item.id] ?? 0) > step) {
            item.position = (item.position + 1) % 16;
          }
        }
      });
      _audio.play(GameSound.step, volume: .12);
      unawaited(HapticFeedback.selectionClick());
    }
    if (!_validToken(token)) return;
    _resolveTravel();
    _resolutionTimer?.cancel();
    _resolutionTimer = Timer(const Duration(milliseconds: 1800), () {
      if (_validToken(token)) _startMinigame();
    });
  }

  void _resolveTravel() {
    final destination = _destinationForHuman;
    for (final item in _players) {
      final destinationId = item.destinationId;
      if (destinationId == null) continue;
      final destination = _destinations.firstWhere(
        (entry) => entry.id == destinationId,
      );
      final isNew = item.memories.add(destination.id);
      if (isNew) item.memoryPoints += 3;
      item.reaction = BoardAvatarReaction.happy;
    }
    _eventLine = destination.eventLine;
    _feedbackSequence++;
    _feedback = _TurnFeedback(
      sequence: _feedbackSequence,
      title: '¡DESTINO DESBLOQUEADO!',
      detail: '${destination.name}: ${destination.memoryName}.',
      tone: _FeedbackTone.positive,
      amount: human.totalScore - _roundScoreBefore,
    );
    _sceneEffect = BoardSceneEffect(
      sequence: _feedbackSequence,
      kind: BoardSceneEffectKind.celebration,
      targetPlayerId: human.id,
      amount: human.totalScore - _roundScoreBefore,
    );
    _message = _eventLine;
    _audio.play(GameSound.destinationReveal, volume: .75);
    unawaited(HapticFeedback.mediumImpact());
    setState(() => _phase = _Phase.resolving);
  }

  void _startMinigame() {
    if (!mounted) return;
    _eventSeconds = 3;
    _phase = _Phase.minigameIntro;
    _message = 'La parada termina con ${activeMinigameDefinition.title}.';
    _audio.play(GameSound.event, volume: .72);
    setState(() {});
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _phase != _Phase.minigameIntro) {
        timer.cancel();
      } else if (_eventSeconds <= 1) {
        timer.cancel();
        _beginMinigame();
      } else {
        setState(() => _eventSeconds--);
        _audio.play(GameSound.countdown, volume: .52);
      }
    });
  }

  void _beginMinigame() {
    if (!mounted || _phase != _Phase.minigameIntro) return;
    _miniSeconds = activeMinigameDefinition.durationSeconds;
    _miniScore = 0;
    _minigameInputs.clear();
    _minigameStandings = <MinigameStanding>[];
    _minigameStopwatch
      ..reset()
      ..start();
    _phase = _Phase.minigame;
    _message = '¡A jugar!';
    _audio.play(GameSound.minigameStart, volume: .72);
    setState(() {});
    _miniTimer?.cancel();
    _miniTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _phase != _Phase.minigame) {
        timer.cancel();
      } else if (_miniSeconds <= 1) {
        timer.cancel();
        _finishMinigame();
      } else {
        setState(() => _miniSeconds--);
      }
    });
  }

  void _updateMinigameScore(int rawScore) {
    if (!mounted || _phase != _Phase.minigame) return;
    setState(() => _miniScore = rawScore);
  }

  void _recordMinigameInput(String action, double value) {
    if (_phase != _Phase.minigame) return;
    _minigameInputs.add(
      MinigameInputEvent(
        elapsedMilliseconds: _minigameStopwatch.elapsedMilliseconds,
        action: action,
        value: value,
      ),
    );
  }

  void _playMinigameCue(MinigameCue cue) {
    if (_phase != _Phase.minigame) return;
    switch (cue) {
      case MinigameCue.success:
        _audio.play(GameSound.success, volume: .42);
        unawaited(HapticFeedback.selectionClick());
      case MinigameCue.miss:
        _audio.play(GameSound.miss, volume: .48);
        unawaited(HapticFeedback.mediumImpact());
      case MinigameCue.perfect:
        _audio.play(GameSound.perfect, volume: .62);
        unawaited(HapticFeedback.heavyImpact());
    }
  }

  void _finishMinigame() {
    if (_phase != _Phase.minigame) return;
    _miniTimer?.cancel();
    _minigameStopwatch.stop();
    final humanScore = normalizeMinigameScore(activeMinigame, _miniScore);
    final botRandom = math.Random(_minigameSeed + 701);
    final scores = <String, int>{
      human.id: humanScore,
      for (final item in _players.skip(1)) item.id: 38 + botRandom.nextInt(63),
    };
    if (_assignment.soloPlayerId != null) {
      scores[_assignment.soloPlayerId!] =
          (scores[_assignment.soloPlayerId!]! + 15).clamp(0, 100);
    }
    final teamScores = <int, int>{};
    for (final item in _players) {
      teamScores[item.team] = (teamScores[item.team] ?? 0) + scores[item.id]!;
    }
    final ranked = <_Player>[..._players]
      ..sort((a, b) {
        final score = _roundMode == TravelRoundMode.freeForAll
            ? scores[b.id]!.compareTo(scores[a.id]!)
            : teamScores[b.team]!.compareTo(teamScores[a.team]!);
        return score == 0 ? scores[b.id]!.compareTo(scores[a.id]!) : score;
      });
    const prizes = <int>[4, 3, 2, 1];
    final standings = <MinigameStanding>[];
    for (var index = 0; index < ranked.length; index++) {
      final item = ranked[index];
      item.miniPoints += ranked.length - index;
      item.reaction = index == 0
          ? BoardAvatarReaction.happy
          : BoardAvatarReaction.shocked;
      standings.add(
        MinigameStanding(
          playerId: item.id,
          score: scores[item.id]!,
          rank: index + 1,
          prize: prizes[index],
        ),
      );
    }
    _minigameStandings = standings;
    _message = '¡Minijuego terminado!';
    _phase = _Phase.minigameResults;
    _audio.play(GameSound.minigameFinish, volume: .78);
    _audio.play(GameSound.crowdApplause, volume: .52);
    setState(() {});
    _postcardTimer?.cancel();
    _postcardTimer = Timer(const Duration(milliseconds: 2800), _showPostcard);
  }

  void _showPostcard() {
    if (!mounted || _phase != _Phase.minigameResults) return;
    final destination = _destinationForHuman;
    final earned = math.max(1, human.totalScore - _roundScoreBefore);
    _postcard = PostcardMoment(
      round: _round,
      destination: destination,
      caption: _postcardCaption,
      sticker: _postcardSticker,
      score: earned,
    );
    _phase = _Phase.postcard;
    _audio.play(GameSound.postcardShutter, volume: .7);
    setState(() {});
    _postcardTimer?.cancel();
    _postcardTimer = Timer(const Duration(milliseconds: 2600), _leavePostcard);
  }

  void _leavePostcard() {
    if (!mounted || _phase != _Phase.postcard) return;
    if (_round == _totalRounds) {
      _showResults();
      return;
    }
    setState(() {
      _round++;
      _matchSequence++;
      _prepareRound();
    });
    _audio.play(GameSound.nextStop, volume: .62);
  }

  void _showResults() {
    _postcardTimer?.cancel();
    _phase = _Phase.results;
    _audio.play(GameSound.albumComplete, volume: .8);
    setState(() {});
  }

  void _restart() {
    _phaseToken++;
    _countdownTimer?.cancel();
    _miniTimer?.cancel();
    _resolutionTimer?.cancel();
    _postcardTimer?.cancel();
    for (final item in _players) {
      item
        ..position = 0
        ..memoryPoints = 0
        ..miniPoints = 0
        ..team = 0
        ..destinationId = null
        ..memories.clear()
        ..reaction = BoardAvatarReaction.idle;
    }
    _round = 1;
    _minigameOrder = seededMinigameOrder(_seed + _matchSequence + 1);
    _selectedDestinationIndex = 0;
    _inspectedPlayerId = null;
    _prepareRound();
    setState(() {});
  }

  TravelDestination get _destinationForHuman => _destinations.firstWhere(
    (item) => item.id == (human.destinationId ?? selectedDestination.id),
  );

  String get _postcardCaption {
    final highestOther = _players
        .where((item) => item.id != human.id)
        .map((item) => item.totalScore)
        .reduce(math.max);
    if (human.totalScore > highestOther) {
      return 'La remontada quedó en la foto.';
    }
    return switch (_roundMode) {
      TravelRoundMode.freeForAll => 'Nadie salió ileso de la parada.',
      TravelRoundMode.twoVsTwo => 'La coordinación hizo la diferencia.',
      TravelRoundMode.threeVsOne => 'Una persona contra todo el grupo.',
    };
  }

  IconData get _postcardSticker => switch (_roundMode) {
    TravelRoundMode.freeForAll => Icons.camera_alt_rounded,
    TravelRoundMode.twoVsTwo => Icons.handshake_rounded,
    TravelRoundMode.threeVsOne => Icons.flash_on_rounded,
  };

  TravelTeamAssignment _buildAssignment() {
    if (_roundMode == TravelRoundMode.freeForAll) {
      for (final item in _players) {
        item.team = item.id.hashCode;
      }
      return const TravelTeamAssignment(
        teamByPlayer: <String, int>{},
        soloPlayerId: null,
      );
    }
    final byPlayer = <String, int>{};
    String? solo;
    if (_roundMode == TravelRoundMode.twoVsTwo) {
      for (var index = 0; index < _players.length; index++) {
        final team = index.isEven ? 0 : 1;
        _players[index].team = team;
        byPlayer[_players[index].id] = team;
      }
    } else {
      final soloIndex = (_round + _matchSequence) % _players.length;
      for (var index = 0; index < _players.length; index++) {
        final isSolo = index == soloIndex;
        _players[index].team = isSolo ? 2 : 0;
        byPlayer[_players[index].id] = _players[index].team;
        if (isSolo) solo = _players[index].id;
      }
    }
    return TravelTeamAssignment(teamByPlayer: byPlayer, soloPlayerId: solo);
  }

  bool _validToken(int token) => mounted && token == _phaseToken;

  int get _minigameSeed =>
      _seed + _matchSequence * 1009 + _round * 97 + activeMinigame.index;

  IconData _characterIcon(String characterId) => switch (characterId) {
    'volt' => Icons.bolt_rounded,
    'bot' => Icons.smart_toy_rounded,
    'místico' => Icons.auto_awesome_rounded,
    'cometa' => Icons.rocket_launch_rounded,
    _ => Icons.person_rounded,
  };

  Color _tileColor(int index) {
    const colors = <Color>[
      Color(0xFF4F7CFF),
      Color(0xFFFFB83D),
      Color(0xFFB98CFF),
      Color(0xFF36C991),
    ];
    return colors[index % colors.length];
  }

  BoardVisualMarker _tileMarker(int index) {
    if (index == 0) return BoardVisualMarker.start;
    if (index == 4 || index == 10) return BoardVisualMarker.photo;
    if (index == 7 || index == 13) return BoardVisualMarker.event;
    return BoardVisualMarker.attraction;
  }
}

class _DiceRollOverlay extends StatelessWidget {
  const _DiceRollOverlay({required this.value, required this.color, super.key});

  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 560),
      curve: Curves.easeOutBack,
      builder: (context, progress, child) {
        return Center(
          child: Transform.translate(
            offset: Offset(0, math.sin(progress * math.pi) * -18),
            child: Transform.rotate(
              // A flat 2D spin keeps the die readable and avoids the broken
              // perspective cue that made the old animation look accidental.
              angle: progress * math.pi * 2.4,
              child: child,
            ),
          ),
        );
      },
      child: Container(
        key: const ValueKey<String>('dice-face'),
        width: 82,
        height: 82,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFF252D57),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: color, width: 3),
          boxShadow: <BoxShadow>[
            BoxShadow(color: color.withValues(alpha: .35), blurRadius: 24),
          ],
        ),
        child: Text(
          '$value',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 42,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _ResolutionFeedbackCard extends StatelessWidget {
  const _ResolutionFeedbackCard({required this.feedback, super.key});

  final _TurnFeedback feedback;

  @override
  Widget build(BuildContext context) {
    final color = switch (feedback.tone) {
      _FeedbackTone.positive => const Color(0xFF7CFFEA),
      _FeedbackTone.negative => const Color(0xFFFF5E7A),
      _FeedbackTone.warning => const Color(0xFFFFD166),
      _FeedbackTone.neutral => Colors.white,
    };
    return Card(
      color: const Color(0xEE252D57),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color.withValues(alpha: .7)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: <Widget>[
            Icon(Icons.photo_camera_rounded, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    feedback.title,
                    style: TextStyle(color: color, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    feedback.detail,
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ),
            ),
            if (feedback.amount != null)
              Text(
                '+${feedback.amount}',
                style: TextStyle(color: color, fontWeight: FontWeight.w900),
              ),
          ],
        ),
      ),
    );
  }
}
