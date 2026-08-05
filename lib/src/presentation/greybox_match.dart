// ignore_for_file: prefer_interpolation_to_compose_strings
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: unnecessary_underscores

import 'dart:async';
import 'dart:math';

import 'package:flame/game.dart';
import 'package:casilla_caos_domain/game_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'casilla_caos_board_game.dart';
import 'board_visual_model.dart';
import 'game_audio.dart';
import 'minigame_arenas.dart';
import 'minigames.dart';

class GreyboxMatchPage extends StatefulWidget {
  const GreyboxMatchPage({super.key});

  @override
  State<GreyboxMatchPage> createState() => _GreyboxMatchPageState();
}

enum _Phase {
  roll,
  rolling,
  moving,
  resolving,
  property,
  market,
  sabotage,
  minigameIntro,
  minigame,
  minigameResults,
  results,
}

enum _FeedbackTone { positive, negative, warning, neutral, shield }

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
    this.characterId = 'spark',
    this.skinId = 'default',
  });
  final String id;
  final String name;
  final Color color;
  final bool human;
  final String characterId;
  final String skinId;
  int position = 0;
  int cash = 100;
  final Set<String> properties = <String>{};
  int miniPoints = 0;
  int? protectedUntil;
  String? lastTarget;
  BoardAvatarReaction reaction = BoardAvatarReaction.idle;
}

class _Property {
  _Property(this.definition);
  final PropertyDefinition definition;
  String? owner;
}

class _GreyboxMatchPageState extends State<GreyboxMatchPage>
    with WidgetsBindingObserver {
  static const List<Color> _colors = <Color>[
    Color(0xFF4F7CFF),
    Color(0xFFFF5E7A),
    Color(0xFFFFB83D),
    Color(0xFF36C991),
  ];

  final GameConfig _config = GameConfig.beta();
  final Random _random = Random(20260729);
  late final GameAudioController _audio;
  late final List<_Player> _players = <_Player>[
    for (var i = 0; i < 4; i++)
      _Player(
        'player-' + (i + 1).toString(),
        i == 0 ? 'Tu' : 'Jugador ' + (i + 1).toString(),
        _colors[i],
        i == 0,
        characterId: switch (i) {
          0 => 'volt',
          1 => 'bot',
          2 => 'místico',
          _ => 'cometa',
        },
        skinId: switch (i) {
          1 => 'neon',
          2 => 'sunset',
          _ => 'default',
        },
      ),
  ];
  late final Map<String, _Property> _properties = <String, _Property>{
    for (final item in _config.properties) item.id: _Property(item),
  };
  late final BoardVisualConfig _boardVisualConfig = BoardVisualConfig(
    tiles: <BoardVisualTile>[
      for (var index = 0; index < _config.board.length; index++)
        BoardVisualTile(
          gridPosition: BoardVisualConfig.standardPerimeter[index],
          color: _tileColor(_config.board[index]),
          marker: _markerForTile(_config.board[index]),
        ),
    ],
    path: BoardVisualConfig.standardPerimeter,
  );
  late final CasillaCaosBoardGame _boardGame = CasillaCaosBoardGame(
    config: _boardVisualConfig,
    initialSnapshot: _visualSnapshot(),
  );

  _Phase _phase = _Phase.roll;
  int _round = 1;
  int _turn = 0;
  int _active = 0;
  int? _roll;
  String? _pendingProperty;
  String _message = 'Tu turno: lanza el dado.';
  bool _busy = false;
  Timer? _botTimer;
  Timer? _turnTimer;
  Timer? _eventTimer;
  Timer? _miniTimer;
  Timer? _podiumTimer;
  int _eventSeconds = 3;
  int _miniSeconds = 20;
  int _miniScore = 0;
  int _matchSequence = 0;
  late List<MinigameId> _minigameOrder = seededMinigameOrder(20260729);
  final Stopwatch _minigameStopwatch = Stopwatch();
  final List<MinigameInputEvent> _minigameInputs = <MinigameInputEvent>[];
  List<MinigameStanding> _minigameStandings = <MinigameStanding>[];
  BoardCameraMode _cameraMode = BoardCameraMode.dynamic;
  String? _inspectedPlayerId;
  _TurnFeedback? _feedback;
  BoardSceneEffect? _sceneEffect;
  int _feedbackSequence = 0;
  bool _audioEnabled = true;

  _Player get player => _players[_active];
  bool get humanTurn => player.human;
  MinigameId get _activeMinigame => _minigameOrder[_round ~/ 2 - 1];
  MinigameDefinition get _activeMinigameDefinition =>
      minigameDefinitions[_activeMinigame]!;
  int get _minigameSeed =>
      20260729 + _matchSequence * 1009 + _round * 97 + _activeMinigame.index;

  @override
  void initState() {
    super.initState();
    final bindingName = WidgetsBinding.instance.runtimeType.toString();
    _audio = GameAudioController(
      platformPlaybackEnabled: !bindingName.contains(
        'TestWidgetsFlutterBinding',
      ),
    );
    WidgetsBinding.instance.addObserver(this);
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
    _botTimer?.cancel();
    _turnTimer?.cancel();
    _eventTimer?.cancel();
    _miniTimer?.cancel();
    _podiumTimer?.cancel();
    _minigameStopwatch.stop();
    unawaited(_audio.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFF10152C),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(
          _phase == _Phase.results
              ? 'Resultado'
              : _phase == _Phase.minigameIntro ||
                    _phase == _Phase.minigame ||
                    _phase == _Phase.minigameResults
              ? 'Evento especial'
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
            tooltip: 'Elegir cámara',
            initialValue: _cameraMode,
            onSelected: (mode) => setState(() => _cameraMode = mode),
            icon: Icon(
              _cameraMode == BoardCameraMode.dynamic
                  ? Icons.videocam_rounded
                  : Icons.grid_view_rounded,
            ),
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
            : _phase == _Phase.minigameIntro ||
                  _phase == _Phase.minigame ||
                  _phase == _Phase.minigameResults
            ? _eventStage(theme)
            : _match(theme),
      ),
    );
  }

  Widget _match(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Ronda ' +
                          _round.toString() +
                          ' de ' +
                          _config.rounds.toString(),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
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
              if (_phase != _Phase.minigame)
                Chip(
                  avatar: CircleAvatar(
                    backgroundColor: player.color,
                    radius: 8,
                  ),
                  label: Text(
                    humanTurn ? 'TU TURNO' : player.name.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  backgroundColor: Colors.white,
                ),
            ],
          ),
          const SizedBox(height: 10),
          _board(),
          const SizedBox(height: 10),
          _playersStrip(theme),
          if (!humanTurn || _inspectedPlayerId != null) ...<Widget>[
            const SizedBox(height: 10),
            _playerInspector(theme),
          ],
          const SizedBox(height: 10),
          _actions(),
        ],
      ),
    );
  }

  Widget _eventStage(ThemeData theme) {
    final intro = _phase == _Phase.minigameIntro;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Column(
        children: <Widget>[
          _eventStatus(theme),
          const SizedBox(height: 8),
          Expanded(
            child: intro
                ? _eventIntro(theme)
                : _phase == _Phase.minigameResults
                ? _minigamePodium(theme)
                : _minigameArena(theme),
          ),
        ],
      ),
    );
  }

  Widget _eventStatus(ThemeData theme) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Ronda ' +
                    _round.toString() +
                    ' de ' +
                    _config.rounds.toString(),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                _phase == _Phase.minigameIntro
                    ? 'Todos juegan: preparen sus dedos.'
                    : _phase == _Phase.minigameResults
                    ? 'Resultados y premios del evento.'
                    : 'Evento activo: cada punto puede cambiar la partida.',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xFFFFD166).withValues(alpha: .16),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFFD166)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.groups_rounded, color: Color(0xFFFFD166), size: 16),
              SizedBox(width: 5),
              Text(
                'TODOS',
                style: TextStyle(
                  color: Color(0xFFFFD166),
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _eventIntro(ThemeData theme) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boardSide = min(constraints.maxWidth, constraints.maxHeight);
        return Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Center(
              child: SizedBox(
                width: boardSide,
                height: boardSide,
                child: _board(),
              ),
            ),
            const Positioned.fill(child: ColoredBox(color: Color(0xB810152C))),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Card(
                  color: const Color(0xF2252D57),
                  elevation: 18,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                    side: const BorderSide(
                      color: Color(0x66FFD166),
                      width: 1.5,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: _activeMinigameDefinition.accent,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _activeMinigameDefinition.icon,
                            color: const Color(0xFF10152C),
                            size: 42,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'EVENTO PARA TODOS',
                          style: TextStyle(
                            color: Color(0xFFFFD166),
                            fontSize: 11,
                            letterSpacing: 1.4,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _activeMinigameDefinition.title.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _activeMinigameDefinition.instructions,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _eventSeconds.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 44,
                            height: .95,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const Text(
                          'PREPARATE',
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
            ),
          ],
        );
      },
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
            if (_phase == _Phase.rolling && _roll != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: _DiceRollOverlay(
                    key: ValueKey<int>(_roll!),
                    value: _roll!,
                    color: player.color,
                  ),
                ),
              ),
            if (_phase == _Phase.resolving && _feedback != null)
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: IgnorePointer(
                  child: _ResolutionFeedbackCard(feedback: _feedback!),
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
            seat: index,
            id: _players[index].id,
            position: _players[index].position,
            color: _players[index].color,
            characterId: _players[index].characterId,
            skinId: _players[index].skinId,
            reaction: _players[index].reaction,
          ),
      ],
      roll: _roll,
      activePlayerId: player.id,
      cameraMode: _phase == _Phase.minigameIntro
          ? BoardCameraMode.overview
          : _cameraMode,
      cameraStage: switch (_phase) {
        _Phase.moving => BoardCameraStage.moving,
        _Phase.resolving ||
        _Phase.property ||
        _Phase.market ||
        _Phase.sabotage => BoardCameraStage.resolving,
        _ => BoardCameraStage.turn,
      },
      effect: _sceneEffect,
    );
  }

  Widget _playersStrip(ThemeData theme) {
    return SizedBox(
      height: 82,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _players.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = _players[index];
          final inspected = _inspectedPlayerId == item.id;
          return Material(
            color: item == player
                ? item.color.withValues(alpha: .22)
                : Colors.white.withValues(alpha: .08),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: inspected
                    ? Colors.white
                    : item == player
                    ? item.color
                    : Colors.white12,
                width: inspected ? 1.5 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: ValueKey<String>('player-card-${item.id}'),
              onTap: () => setState(() {
                _inspectedPlayerId = inspected ? null : item.id;
              }),
              child: SizedBox(
                width: 142,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          CircleAvatar(
                            backgroundColor: item.color,
                            radius: 10,
                            child: Icon(
                              _characterIcon(item.characterId),
                              color: Colors.white,
                              size: 12,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              item.name,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (item == player)
                            const Icon(
                              Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 15,
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '\$${item.cash}  •  ${item.properties.length} negocios',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                      Text(
                        'Casilla ${item.position + 1}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white54,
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
      orElse: () => _players.firstWhere((item) => item.human),
    );
    final propertyNames = inspected.properties.map(_propertyName).toList();
    return AnimatedContainer(
      key: ValueKey<String>('player-inspector-${inspected.id}'),
      duration: const Duration(milliseconds: 220),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1B2348),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: inspected.color.withValues(alpha: .7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 17,
                backgroundColor: inspected.color,
                child: Icon(
                  _characterIcon(inspected.characterId),
                  color: Colors.white,
                  size: 19,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      inspected.human
                          ? 'MI PARTIDA'
                          : 'VIENDO A ${inspected.name.toUpperCase()}',
                      style: TextStyle(
                        color: inspected.color,
                        fontSize: 10,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Patrimonio estimado: \$${_worth(inspected)}',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '#${_standings().indexOf(inspected) + 1}',
                style: const TextStyle(
                  color: Color(0xFFFFD166),
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: <Widget>[
              _statPill(Icons.payments_rounded, '\$${inspected.cash}'),
              _statPill(
                Icons.location_on_rounded,
                'Casilla ${inspected.position + 1}',
              ),
              _statPill(
                Icons.storefront_rounded,
                '${inspected.properties.length} negocios',
              ),
              if (inspected.protectedUntil != null &&
                  inspected.protectedUntil! >= _round)
                _statPill(Icons.shield_rounded, 'Protegido'),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            propertyNames.isEmpty
                ? 'Todavía no tiene propiedades.'
                : 'Propiedades: ${propertyNames.join(', ')}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _statPill(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, color: Colors.white60, size: 14),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  IconData _characterIcon(String characterId) {
    return switch (characterId) {
      'volt' => Icons.bolt_rounded,
      'bot' => Icons.smart_toy_rounded,
      'místico' => Icons.auto_awesome_rounded,
      'cometa' => Icons.rocket_launch_rounded,
      _ => Icons.person_rounded,
    };
  }

  Widget _actions() {
    if (_phase == _Phase.roll) {
      return Card(
        color: Colors.white.withValues(alpha: .1),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  humanTurn
                      ? 'Tu decides el siguiente paso.'
                      : 'El bot esta pensando...',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: humanTurn && !_busy ? _rollHuman : null,
                icon: const Icon(Icons.casino),
                label: const Text('Lanzar'),
              ),
            ],
          ),
        ),
      );
    }
    if (_phase == _Phase.rolling)
      return _info('El dado está rodando...', Icons.casino_rounded);
    if (_phase == _Phase.moving)
      return _info('Moviendo ficha...', Icons.directions_run);
    if (_phase == _Phase.resolving)
      return _info('Resolviendo la casilla...', Icons.auto_awesome_rounded);
    if (_phase == _Phase.property) {
      final item = _pendingProperty == null
          ? null
          : _properties[_pendingProperty!];
      if (item == null) return const SizedBox.shrink();
      return _decision(
        'Negocio libre',
        _propertyName(item.definition.id) +
            ' cuesta ' +
            item.definition.price.toString() +
            ' monedas.',
        <Widget>[
          OutlinedButton(
            key: const ValueKey<String>('property-pass'),
            onPressed: () => _decideProperty(false),
            child: const Text('Pasar'),
          ),
          FilledButton(
            key: const ValueKey<String>('property-buy'),
            onPressed: () => _decideProperty(true),
            child: const Text('Comprar'),
          ),
        ],
      );
    }
    if (_phase == _Phase.market) {
      return _decision('Mercado', 'Elige una ventaja pequena.', <Widget>[
        OutlinedButton(
          key: const ValueKey<String>('market-coins'),
          onPressed: () => _decideMarket(false),
          child: const Text('+5 monedas'),
        ),
        FilledButton(
          onPressed: () => _decideMarket(true),
          child: const Text('Proteccion'),
        ),
      ]);
    }
    if (_phase == _Phase.sabotage) {
      final targets = _players
          .where((item) => item != player && item.id != player.lastTarget)
          .toList();
      return _decision(
        'Elige a quien sabotear',
        'Roba hasta 8 monedas.',
        <Widget>[
          for (final target in targets)
            FilledButton.tonal(
              key: ValueKey<String>('sabotage-${target.id}'),
              onPressed: () => _decideSabotage(target),
              child: Text(target.name),
            ),
        ],
      );
    }
    return const SizedBox.shrink();
  }

  Widget _decision(String title, String subtitle, List<Widget> actions) {
    return Card(
      color: const Color(0xFF252D57),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: actions),
          ],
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
            Icon(icon, color: Colors.white70),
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

  Widget _minigameArena(ThemeData theme) {
    final definition = _activeMinigameDefinition;
    return Card(
      key: ValueKey<String>('minigame-${definition.protocolId}'),
      margin: EdgeInsets.zero,
      color: const Color(0xFF252D57),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: definition.accent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    definition.icon,
                    color: const Color(0xFF10152C),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    definition.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Text(
                  _miniSeconds.toString() + ' s',
                  style: TextStyle(
                    color: definition.accent,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              definition.instructions,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: switch (_activeMinigame) {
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
                    'Puntos: ' +
                        normalizeMinigameScore(
                          _activeMinigame,
                          _miniScore,
                        ).toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  'Premio max. 16 monedas',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _minigamePodium(ThemeData theme) {
    final definition = _activeMinigameDefinition;
    return Card(
      key: const ValueKey<String>('minigame-podium'),
      margin: EdgeInsets.zero,
      color: const Color(0xFF252D57),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: <Widget>[
            Icon(
              Icons.emoji_events_rounded,
              color: definition.accent,
              size: 54,
            ),
            const SizedBox(height: 4),
            Text(
              'RESULTADOS',
              style: theme.textTheme.titleLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              definition.title,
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
                separatorBuilder: (_, __) => const SizedBox(height: 7),
                itemBuilder: (context, index) {
                  final standing = _minigameStandings[index];
                  final participant = _players.firstWhere(
                    (item) => item.id == standing.playerId,
                  );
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
                            participant.name,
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
              'Volviendo al tablero...',
              style: TextStyle(color: Colors.white54, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _results(ThemeData theme) {
    final standings = _standings();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        const Icon(Icons.emoji_events, color: Color(0xFFFFD166), size: 70),
        const SizedBox(height: 8),
        Text(
          'Gana ' + standings.first.name,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'La partida termino. Revisa que paso y juega otra vez.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70),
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
                  (index + 1).toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              title: Text(
                standings[index].name + '  •  #' + (index + 1).toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              subtitle: Text(
                standings[index].properties.length.toString() +
                    ' negocios  •  ' +
                    standings[index].miniPoints.toString() +
                    ' puntos de minijuego',
                style: const TextStyle(color: Colors.white70),
              ),
              trailing: Text(
                String.fromCharCode(36) + _worth(standings[index]).toString(),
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

  void _rollHuman() {
    if (humanTurn && !_busy) _performTurn();
  }

  void _scheduleBot() {
    _botTimer?.cancel();
    _botTimer = Timer(const Duration(milliseconds: 650), () {
      if (mounted && _phase == _Phase.roll && !humanTurn) _performTurn();
    });
  }

  Future<void> _performTurn() async {
    if (_busy || _phase != _Phase.roll) return;
    _busy = true;
    final current = player;
    final value = _random.nextInt(6) + 1;
    setState(() {
      for (final item in _players) {
        item.reaction = BoardAvatarReaction.idle;
      }
      _feedback = null;
      _sceneEffect = null;
      _phase = _Phase.rolling;
      _roll = value;
      _message = '${current.name} está lanzando el dado...';
    });
    _audio.play(GameSound.roll, volume: .48);
    unawaited(HapticFeedback.mediumImpact());
    await Future<void>.delayed(const Duration(milliseconds: 620));
    if (!mounted) return;
    setState(() {
      _phase = _Phase.moving;
      _message = '${current.name} sacó $value. ¡Avanza!';
    });
    for (var step = 0; step < value; step++) {
      await Future<void>.delayed(const Duration(milliseconds: 190));
      if (!mounted) return;
      final crossed = current.position == _config.boardSize - 1;
      setState(() {
        current.position = (current.position + 1) % _config.boardSize;
        if (crossed) current.cash += _config.startBonus;
      });
      _audio.play(GameSound.step, volume: .2);
      unawaited(HapticFeedback.selectionClick());
      if (crossed) _audio.play(GameSound.coin, volume: .3);
    }
    if (!mounted) return;
    _busy = false;
    _resolveLanding(current);
  }

  void _resolveLanding(_Player current) {
    switch (_config.board[current.position]) {
      case StartTile():
        _showFeedback(
          title: 'INICIO',
          detail: '${current.name} llegó a Inicio.',
          tone: _FeedbackTone.neutral,
          target: current,
          targetReaction: BoardAvatarReaction.happy,
          effectKind: BoardSceneEffectKind.celebration,
          sound: GameSound.event,
        );
        _finishTurn();
      case BusinessTile(:final propertyId):
        _business(current, propertyId);
      case EventTile():
        _event(current);
      case MarketTile():
        _market(current);
      case TaxTile(:final amount):
        _pay(current, amount);
        _showFeedback(
          title: 'IMPUESTO',
          detail: '${current.name} pagó $amount monedas.',
          tone: _FeedbackTone.negative,
          amount: -amount,
          source: current,
          sourceReaction: BoardAvatarReaction.upset,
          sound: GameSound.pay,
        );
        _finishTurn();
      case BonusTile(:final amount):
        current.cash += amount;
        _showFeedback(
          title: '¡BONO!',
          detail: '${current.name} recibió $amount monedas.',
          tone: _FeedbackTone.positive,
          amount: amount,
          target: current,
          targetReaction: BoardAvatarReaction.happy,
          sound: GameSound.coin,
        );
        _finishTurn();
      case SabotageTile(:final amount):
        _sabotage(current, amount);
      case RestTile():
        _showFeedback(
          title: 'DESCANSO',
          detail: '${current.name} tomó un respiro.',
          tone: _FeedbackTone.neutral,
          target: current,
          targetReaction: BoardAvatarReaction.happy,
          effectKind: BoardSceneEffectKind.celebration,
          sound: GameSound.event,
        );
        _finishTurn();
    }
    if (mounted) setState(() {});
  }

  void _business(_Player current, String id) {
    final property = _properties[id]!;
    if (property.owner == null) {
      if (current.cash < property.definition.price) {
        _showFeedback(
          title: 'FONDOS INSUFICIENTES',
          detail: '${current.name} no puede comprar ${_propertyName(id)}.',
          tone: _FeedbackTone.negative,
          target: current,
          targetReaction: BoardAvatarReaction.upset,
          effectKind: BoardSceneEffectKind.impact,
          sound: GameSound.pay,
        );
        _finishTurn();
      } else if (current.human) {
        _pendingProperty = id;
        _phase = _Phase.property;
        _message = 'Puedes comprar ' + _propertyName(id) + '.';
      } else {
        if (_completes(current, id) ||
            current.cash - property.definition.price >= 15) {
          _buy(current, property);
          _showFeedback(
            title: 'NEGOCIO COMPRADO',
            detail:
                '${current.name} compró ${_propertyName(property.definition.id)}.',
            tone: _FeedbackTone.positive,
            amount: -property.definition.price,
            source: current,
            sourceReaction: BoardAvatarReaction.happy,
            sound: GameSound.buy,
          );
        } else {
          _showFeedback(
            title: 'OPORTUNIDAD PASADA',
            detail: '${current.name} dejó pasar el negocio.',
            tone: _FeedbackTone.neutral,
            target: current,
            effectKind: BoardSceneEffectKind.none,
            sound: GameSound.event,
          );
        }
        _finishTurn();
      }
      return;
    }
    if (property.owner != current.id) {
      final owner = _players.firstWhere((item) => item.id == property.owner);
      final rent = _rent(property);
      _pay(current, rent, creditor: owner);
      _showFeedback(
        title: '¡PAGA RENTA!',
        detail: '${current.name} pagó $rent monedas a ${owner.name}.',
        tone: _FeedbackTone.negative,
        amount: -rent,
        source: current,
        target: owner,
        sourceReaction: BoardAvatarReaction.upset,
        targetReaction: BoardAvatarReaction.happy,
        sound: GameSound.pay,
      );
    } else {
      _showFeedback(
        title: 'VISITA DEL DUEÑO',
        detail: '${current.name} visitó su propio negocio.',
        tone: _FeedbackTone.neutral,
        target: current,
        targetReaction: BoardAvatarReaction.happy,
        effectKind: BoardSceneEffectKind.celebration,
        sound: GameSound.event,
      );
    }
    _finishTurn();
  }

  void _event(_Player current) {
    final event = _random.nextInt(4);
    if (event == 0) {
      current.cash += 8;
      _showFeedback(
        title: 'BUENA PROPINA',
        detail: '${current.name} recibió 8 monedas.',
        tone: _FeedbackTone.positive,
        amount: 8,
        target: current,
        targetReaction: BoardAvatarReaction.happy,
        sound: GameSound.coin,
      );
    } else if (event == 1) {
      _pay(current, 6);
      _showFeedback(
        title: 'GASTO INESPERADO',
        detail: '${current.name} perdió 6 monedas.',
        tone: _FeedbackTone.negative,
        amount: -6,
        source: current,
        sourceReaction: BoardAvatarReaction.upset,
        sound: GameSound.pay,
      );
    } else if (event == 2) {
      current.cash += 3;
      _showFeedback(
        title: 'MONEDAS ENCONTRADAS',
        detail: '${current.name} encontró 3 monedas.',
        tone: _FeedbackTone.positive,
        amount: 3,
        target: current,
        targetReaction: BoardAvatarReaction.happy,
        sound: GameSound.coin,
      );
    } else {
      _pay(current, 5);
      _showFeedback(
        title: 'INSPECCIÓN',
        detail: '${current.name} pagó 5 monedas.',
        tone: _FeedbackTone.negative,
        amount: -5,
        source: current,
        sourceReaction: BoardAvatarReaction.upset,
        sound: GameSound.pay,
      );
    }
    _finishTurn();
  }

  void _market(_Player current) {
    if (current.human) {
      _phase = _Phase.market;
      _message = 'Elige monedas o proteccion.';
      return;
    }
    if (_worth(current) >= _players.map(_worth).reduce(max)) {
      current.protectedUntil = _round + 1;
      _showFeedback(
        title: 'ESCUDO ACTIVADO',
        detail: '${current.name} bloquea el próximo sabotaje.',
        tone: _FeedbackTone.shield,
        target: current,
        targetReaction: BoardAvatarReaction.protected,
        effectKind: BoardSceneEffectKind.shield,
        sound: GameSound.shield,
      );
    } else {
      current.cash += 5;
      _showFeedback(
        title: 'MERCADO',
        detail: '${current.name} recibió 5 monedas.',
        tone: _FeedbackTone.positive,
        amount: 5,
        target: current,
        targetReaction: BoardAvatarReaction.happy,
        sound: GameSound.coin,
      );
    }
    _finishTurn();
  }

  void _sabotage(_Player current, int amount) {
    final targets = _players
        .where((item) => item != current && item.id != current.lastTarget)
        .toList();
    if (targets.isEmpty) {
      _showFeedback(
        title: 'SIN OBJETIVO',
        detail: 'No hay un rival válido para sabotear.',
        tone: _FeedbackTone.neutral,
        target: current,
        effectKind: BoardSceneEffectKind.none,
        sound: GameSound.event,
      );
      _finishTurn();
    } else if (current.human) {
      _phase = _Phase.sabotage;
      _message =
          'Elige un rival para robarle hasta ' +
          amount.toString() +
          ' monedas.';
    } else {
      targets.sort((a, b) => _worth(b).compareTo(_worth(a)));
      _applySabotage(current, targets.first, amount);
      _finishTurn();
    }
  }

  void _decideProperty(bool buy) {
    final property = _pendingProperty == null
        ? null
        : _properties[_pendingProperty!];
    if (property == null) return;
    if (buy) {
      _buy(player, property);
      _showFeedback(
        title: '¡ES TUYO!',
        detail: 'Compraste ${_propertyName(property.definition.id)}.',
        tone: _FeedbackTone.positive,
        amount: -property.definition.price,
        source: player,
        sourceReaction: BoardAvatarReaction.happy,
        sound: GameSound.buy,
      );
    } else {
      _showFeedback(
        title: 'OPORTUNIDAD PASADA',
        detail: 'Decidiste no comprar este negocio.',
        tone: _FeedbackTone.neutral,
        target: player,
        effectKind: BoardSceneEffectKind.none,
        sound: GameSound.event,
      );
    }
    _pendingProperty = null;
    _finishTurn();
  }

  void _decideMarket(bool protect) {
    if (protect) {
      player.protectedUntil = _round + 1;
      _showFeedback(
        title: 'ESCUDO ACTIVADO',
        detail: 'Te proteges hasta la próxima ronda.',
        tone: _FeedbackTone.shield,
        target: player,
        targetReaction: BoardAvatarReaction.protected,
        effectKind: BoardSceneEffectKind.shield,
        sound: GameSound.shield,
      );
    } else {
      player.cash += 5;
      _showFeedback(
        title: 'DINERO RÁPIDO',
        detail: 'Recibiste 5 monedas.',
        tone: _FeedbackTone.positive,
        amount: 5,
        target: player,
        targetReaction: BoardAvatarReaction.happy,
        sound: GameSound.coin,
      );
    }
    _finishTurn();
  }

  void _decideSabotage(_Player target) {
    _applySabotage(player, target, _config.sabotageAmount);
    _finishTurn();
  }

  void _showFeedback({
    required String title,
    required String detail,
    required _FeedbackTone tone,
    required GameSound sound,
    int? amount,
    _Player? source,
    _Player? target,
    BoardAvatarReaction sourceReaction = BoardAvatarReaction.idle,
    BoardAvatarReaction targetReaction = BoardAvatarReaction.idle,
    BoardSceneEffectKind effectKind = BoardSceneEffectKind.coins,
  }) {
    for (final item in _players) {
      item.reaction = BoardAvatarReaction.idle;
    }
    if (source != null) source.reaction = sourceReaction;
    if (target != null) target.reaction = targetReaction;
    _feedbackSequence++;
    _feedback = _TurnFeedback(
      sequence: _feedbackSequence,
      title: title,
      detail: detail,
      tone: tone,
      amount: amount,
    );
    _sceneEffect = BoardSceneEffect(
      sequence: _feedbackSequence,
      kind: effectKind,
      sourcePlayerId: source?.id,
      targetPlayerId: target?.id,
      amount: amount,
    );
    _message = detail;
    _audio.play(sound);
    if (tone == _FeedbackTone.negative || tone == _FeedbackTone.warning) {
      unawaited(HapticFeedback.heavyImpact());
    } else {
      unawaited(HapticFeedback.lightImpact());
    }
  }

  void _finishTurn() {
    if (!mounted) return;
    _turnTimer?.cancel();
    _phase = _Phase.resolving;
    setState(() {});
    _turnTimer = Timer(const Duration(milliseconds: 1500), _advanceTurn);
  }

  void _advanceTurn() {
    if (!mounted || _phase != _Phase.resolving) return;
    if (_turn == _players.length - 1) {
      if (_round.isEven) {
        _startMinigame();
      } else if (_round == _config.rounds) {
        _showResults();
      } else {
        _round++;
        _turn = 0;
        _startTurn();
      }
    } else {
      _turn++;
      _startTurn();
    }
  }

  void _startTurn() {
    if (!mounted) return;
    _active = (_round - 1 + _turn) % _players.length;
    if (_players[_active].human) {
      _inspectedPlayerId = null;
    } else {
      _inspectedPlayerId ??= _players.firstWhere((item) => item.human).id;
    }
    _pendingProperty = null;
    _feedback = null;
    _sceneEffect = null;
    for (final item in _players) {
      item.reaction = BoardAvatarReaction.idle;
    }
    _phase = _Phase.roll;
    _roll = null;
    setState(() {
      _message = humanTurn
          ? 'Tu turno: lanza el dado.'
          : player.name + ' va a lanzar.';
    });
    if (!humanTurn) _scheduleBot();
  }

  void _startMinigame() {
    _turnTimer?.cancel();
    _eventTimer?.cancel();
    _miniTimer?.cancel();
    _podiumTimer?.cancel();
    _eventSeconds = 3;
    _phase = _Phase.minigameIntro;
    _message = 'Evento para todos: ${_activeMinigameDefinition.title}.';
    _audio.play(GameSound.event, volume: .7);
    setState(() {});
    _eventTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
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
    _miniSeconds = _activeMinigameDefinition.durationSeconds;
    _miniScore = 0;
    _minigameInputs.clear();
    _minigameStandings = <MinigameStanding>[];
    _minigameStopwatch
      ..reset()
      ..start();
    _phase = _Phase.minigame;
    _message = 'Minijuego: ${_activeMinigameDefinition.title}.';
    _audio.play(GameSound.countdown, volume: .7);
    setState(() {});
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
    final humanScore = normalizeMinigameScore(_activeMinigame, _miniScore);
    final botRandom = Random(_minigameSeed + 701);
    final scores = <String, int>{
      _players.first.id: humanScore,
      for (final item in _players.skip(1)) item.id: 38 + botRandom.nextInt(63),
    };
    final ranked = <_Player>[..._players]
      ..sort((a, b) {
        final score = scores[b.id]!.compareTo(scores[a.id]!);
        return score == 0 ? a.id.compareTo(b.id) : score;
      });
    const prizes = <int>[16, 11, 7, 4];
    final standings = <MinigameStanding>[];
    for (var index = 0; index < ranked.length; index++) {
      ranked[index].cash += prizes[index];
      ranked[index].miniPoints += ranked.length - index;
      ranked[index].reaction = index == 0
          ? BoardAvatarReaction.happy
          : BoardAvatarReaction.shocked;
      standings.add(
        MinigameStanding(
          playerId: ranked[index].id,
          score: scores[ranked[index].id]!,
          rank: index + 1,
          prize: prizes[index],
        ),
      );
    }
    _minigameStandings = standings;
    _message = 'Minijuego terminado: obtuviste $humanScore puntos.';
    _phase = _Phase.minigameResults;
    _audio.play(GameSound.minigameFinish, volume: .7);
    setState(() {});
    _podiumTimer?.cancel();
    _podiumTimer = Timer(const Duration(seconds: 3), _leaveMinigameResults);
  }

  void _leaveMinigameResults() {
    if (!mounted || _phase != _Phase.minigameResults) return;
    if (_round == _config.rounds) {
      _showResults();
    } else {
      _round++;
      _turn = 0;
      _startTurn();
    }
  }

  void _showResults() {
    _eventTimer?.cancel();
    _miniTimer?.cancel();
    _podiumTimer?.cancel();
    _minigameStopwatch.stop();
    _phase = _Phase.results;
    setState(() {});
  }

  void _restart() {
    _botTimer?.cancel();
    _turnTimer?.cancel();
    _eventTimer?.cancel();
    _miniTimer?.cancel();
    _podiumTimer?.cancel();
    _minigameStopwatch
      ..stop()
      ..reset();
    setState(() {
      for (final item in _players) {
        item.position = 0;
        item.cash = _config.initialCash;
        item.properties.clear();
        item.miniPoints = 0;
        item.protectedUntil = null;
        item.lastTarget = null;
        item.reaction = BoardAvatarReaction.idle;
      }
      for (final item in _properties.values) item.owner = null;
      _round = 1;
      _turn = 0;
      _active = 0;
      _roll = null;
      _pendingProperty = null;
      _inspectedPlayerId = null;
      _feedback = null;
      _sceneEffect = null;
      _feedbackSequence = 0;
      _matchSequence++;
      _minigameOrder = seededMinigameOrder(20260729 + _matchSequence);
      _minigameInputs.clear();
      _minigameStandings = <MinigameStanding>[];
      _phase = _Phase.roll;
      _message = 'Tu turno: lanza el dado.';
    });
  }

  void _buy(_Player item, _Property property) {
    if (property.owner != null || item.cash < property.definition.price) return;
    item.cash -= property.definition.price;
    item.properties.add(property.definition.id);
    property.owner = item.id;
  }

  void _applySabotage(_Player actor, _Player target, int amount) {
    final protectedTarget =
        target.protectedUntil != null && target.protectedUntil! >= _round;
    final stolen = protectedTarget ? 0 : min(amount, target.cash);
    target.cash -= stolen;
    actor.cash += stolen;
    actor.lastTarget = target.id;
    if (protectedTarget) {
      _showFeedback(
        title: '¡BLOQUEADO!',
        detail: '${target.name} estaba protegido.',
        tone: _FeedbackTone.shield,
        source: actor,
        target: target,
        sourceReaction: BoardAvatarReaction.shocked,
        targetReaction: BoardAvatarReaction.protected,
        effectKind: BoardSceneEffectKind.shield,
        sound: GameSound.shield,
      );
    } else {
      _showFeedback(
        title: '¡SABOTAJE!',
        detail: '${actor.name} robó $stolen monedas a ${target.name}.',
        tone: _FeedbackTone.warning,
        amount: stolen,
        source: target,
        target: actor,
        sourceReaction: BoardAvatarReaction.shocked,
        targetReaction: BoardAvatarReaction.happy,
        sound: GameSound.sabotage,
      );
    }
  }

  void _pay(_Player item, int amount, {_Player? creditor}) {
    final paid = min(item.cash, amount);
    item.cash -= paid;
    if (creditor != null) creditor.cash += paid;
    var remaining = amount - paid;
    if (remaining <= 0) return;
    final ids = item.properties.toList()
      ..sort(
        (a, b) => _properties[a]!.definition.price.compareTo(
          _properties[b]!.definition.price,
        ),
      );
    for (final id in ids) {
      if (remaining <= 0) break;
      remaining -= _properties[id]!.definition.price;
      _properties[id]!.owner = null;
      item.properties.remove(id);
    }
  }

  int _rent(_Property property) {
    final owner = _players.firstWhere((item) => item.id == property.owner);
    final district = _properties.values.where(
      (item) => item.definition.districtId == property.definition.districtId,
    );
    final complete = district.every((item) => item.owner == owner.id);
    return complete
        ? ((property.definition.baseRent * 3) + 1) ~/ 2
        : property.definition.baseRent;
  }

  bool _completes(_Player item, String propertyId) {
    final property = _properties[propertyId]!;
    return _properties.values
        .where(
          (candidate) =>
              candidate.definition.districtId == property.definition.districtId,
        )
        .every(
          (candidate) =>
              candidate.owner == item.id ||
              candidate.definition.id == propertyId,
        );
  }

  int _worth(_Player item) {
    final value = item.properties.fold<int>(
      0,
      (sum, id) => sum + _properties[id]!.definition.price,
    );
    final districts =
        <String>{
              for (final property in _properties.values)
                if (property.owner == item.id) property.definition.districtId,
            }
            .where(
              (district) => _properties.values
                  .where(
                    (property) => property.definition.districtId == district,
                  )
                  .every((property) => property.owner == item.id),
            )
            .length;
    return item.cash + value + districts * 10;
  }

  List<_Player> _standings() {
    final result = <_Player>[..._players]
      ..sort((a, b) {
        final worth = _worth(b).compareTo(_worth(a));
        return worth == 0 ? b.miniPoints.compareTo(a.miniPoints) : worth;
      });
    return result;
  }

  String _propertyName(String id) {
    final parts = id.split('_');
    final first = parts.first;
    return first[0].toUpperCase() + first.substring(1) + ' ' + parts.last;
  }

  Color _tileColor(TileDefinition tile) {
    return switch (tile) {
      StartTile() => const Color(0xFF8B5CF6),
      BusinessTile(:final propertyId) => _districtColor(
        _properties[propertyId]!.definition.districtId,
      ),
      EventTile() => const Color(0xFFE05C9F),
      MarketTile() => const Color(0xFF0EA5A8),
      TaxTile() => const Color(0xFF667085),
      BonusTile() => const Color(0xFF3EAD73),
      SabotageTile() => const Color(0xFFE55B44),
      RestTile() => const Color(0xFF5E6C8A),
    };
  }

  BoardVisualMarker _markerForTile(TileDefinition tile) {
    return switch (tile) {
      StartTile() => BoardVisualMarker.start,
      BusinessTile() => BoardVisualMarker.business,
      EventTile() => BoardVisualMarker.event,
      MarketTile() => BoardVisualMarker.market,
      TaxTile() => BoardVisualMarker.tax,
      BonusTile() => BoardVisualMarker.bonus,
      SabotageTile() => BoardVisualMarker.sabotage,
      RestTile() => BoardVisualMarker.rest,
    };
  }

  Color _districtColor(String district) {
    return switch (district) {
      'barrio' => const Color(0xFF3E8ED0),
      'centro' => const Color(0xFF9C67D5),
      'costa' => const Color(0xFF19A974),
      _ => const Color(0xFFD38B3B),
    };
  }
}

class _DiceRollOverlay extends StatefulWidget {
  const _DiceRollOverlay({super.key, required this.value, required this.color});

  final int value;
  final Color color;

  @override
  State<_DiceRollOverlay> createState() => _DiceRollOverlayState();
}

class _DiceRollOverlayState extends State<_DiceRollOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  )..forward();
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutBack,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0x3310152C),
      child: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Transform.rotate(
              angle: (1 - _controller.value) * pi * 3.4,
              child: Transform.scale(
                scale: .48 + _curve.value * .72,
                child: child,
              ),
            );
          },
          child: Container(
            key: const ValueKey<String>('animated-dice'),
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: widget.color, width: 4),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: widget.color.withValues(alpha: .5),
                  blurRadius: 26,
                  spreadRadius: 5,
                ),
                const BoxShadow(
                  color: Color(0x88000000),
                  blurRadius: 12,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: CustomPaint(painter: _DiceFacePainter(value: widget.value)),
          ),
        ),
      ),
    );
  }
}

class _DiceFacePainter extends CustomPainter {
  const _DiceFacePainter({required this.value});

  final int value;

  static const Map<int, List<Offset>> _dots = <int, List<Offset>>{
    1: <Offset>[Offset(.5, .5)],
    2: <Offset>[Offset(.28, .28), Offset(.72, .72)],
    3: <Offset>[Offset(.28, .28), Offset(.5, .5), Offset(.72, .72)],
    4: <Offset>[
      Offset(.28, .28),
      Offset(.72, .28),
      Offset(.28, .72),
      Offset(.72, .72),
    ],
    5: <Offset>[
      Offset(.28, .28),
      Offset(.72, .28),
      Offset(.5, .5),
      Offset(.28, .72),
      Offset(.72, .72),
    ],
    6: <Offset>[
      Offset(.28, .25),
      Offset(.72, .25),
      Offset(.28, .5),
      Offset(.72, .5),
      Offset(.28, .75),
      Offset(.72, .75),
    ],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF182047);
    for (final dot in _dots[value] ?? _dots[1]!) {
      canvas.drawCircle(
        Offset(size.width * dot.dx, size.height * dot.dy),
        size.shortestSide * .075,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DiceFacePainter oldDelegate) =>
      value != oldDelegate.value;
}

class _ResolutionFeedbackCard extends StatelessWidget {
  const _ResolutionFeedbackCard({required this.feedback});

  final _TurnFeedback feedback;

  @override
  Widget build(BuildContext context) {
    final color = switch (feedback.tone) {
      _FeedbackTone.positive => const Color(0xFF36C991),
      _FeedbackTone.negative => const Color(0xFFFF6B5E),
      _FeedbackTone.warning => const Color(0xFFFFB83D),
      _FeedbackTone.shield => const Color(0xFF7CFFEA),
      _FeedbackTone.neutral => const Color(0xFF8B9CF6),
    };
    final icon = switch (feedback.tone) {
      _FeedbackTone.positive => Icons.monetization_on_rounded,
      _FeedbackTone.negative => Icons.trending_down_rounded,
      _FeedbackTone.warning => Icons.bolt_rounded,
      _FeedbackTone.shield => Icons.shield_rounded,
      _FeedbackTone.neutral => Icons.auto_awesome_rounded,
    };
    return TweenAnimationBuilder<double>(
      key: ValueKey<String>('resolution-feedback-${feedback.sequence}'),
      duration: const Duration(milliseconds: 330),
      curve: Curves.easeOutBack,
      tween: Tween<double>(begin: .7, end: 1),
      builder: (context, value, child) => Transform.scale(
        scale: value,
        alignment: Alignment.bottomCenter,
        child: Opacity(opacity: value.clamp(0, 1), child: child),
      ),
      child: Container(
        key: const ValueKey<String>('resolution-feedback'),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[
              const Color(0xF5252D57),
              Color.lerp(const Color(0xF5252D57), color, .22)!,
            ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color, width: 1.4),
          boxShadow: const <BoxShadow>[
            BoxShadow(color: Color(0x99000000), blurRadius: 14),
          ],
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .18),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    feedback.title,
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      letterSpacing: .8,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    feedback.detail,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (feedback.amount != null) ...<Widget>[
              const SizedBox(width: 8),
              Text(
                feedback.amount! >= 0
                    ? '+\$${feedback.amount}'
                    : '-\$${feedback.amount!.abs()}',
                style: TextStyle(
                  color: color,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
