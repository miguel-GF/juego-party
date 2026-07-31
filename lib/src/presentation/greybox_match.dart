// ignore_for_file: prefer_interpolation_to_compose_strings
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: unnecessary_underscores

import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:casilla_caos_domain/game_domain.dart';
import 'package:flutter/material.dart';

class GreyboxMatchPage extends StatefulWidget {
  const GreyboxMatchPage({super.key});

  @override
  State<GreyboxMatchPage> createState() => _GreyboxMatchPageState();
}

enum _Phase {
  roll,
  moving,
  property,
  market,
  sabotage,
  minigameIntro,
  minigame,
  results,
}

class _Player {
  _Player(this.id, this.name, this.color, this.human);
  final String id;
  final String name;
  final Color color;
  final bool human;
  int position = 0;
  int cash = 100;
  final Set<String> properties = <String>{};
  int miniPoints = 0;
  int? protectedUntil;
  String? lastTarget;
}

class _Property {
  _Property(this.definition);
  final PropertyDefinition definition;
  String? owner;
}

class _GreyboxMatchPageState extends State<GreyboxMatchPage> {
  static const List<ui.Offset> _coords = <ui.Offset>[
    ui.Offset(0, 0),
    ui.Offset(1, 0),
    ui.Offset(2, 0),
    ui.Offset(3, 0),
    ui.Offset(4, 0),
    ui.Offset(4, 1),
    ui.Offset(4, 2),
    ui.Offset(4, 3),
    ui.Offset(4, 4),
    ui.Offset(3, 4),
    ui.Offset(2, 4),
    ui.Offset(1, 4),
    ui.Offset(0, 4),
    ui.Offset(0, 3),
    ui.Offset(0, 2),
    ui.Offset(0, 1),
  ];
  static const List<Color> _colors = <Color>[
    Color(0xFF4F7CFF),
    Color(0xFFFF5E7A),
    Color(0xFFFFB83D),
    Color(0xFF36C991),
  ];

  final GameConfig _config = GameConfig.beta();
  final Random _random = Random(20260729);
  late final List<_Player> _players = <_Player>[
    for (var i = 0; i < 4; i++)
      _Player(
        'player-' + (i + 1).toString(),
        i == 0 ? 'Tu' : 'Jugador ' + (i + 1).toString(),
        _colors[i],
        i == 0,
      ),
  ];
  late final Map<String, _Property> _properties = <String, _Property>{
    for (final item in _config.properties) item.id: _Property(item),
  };

  _Phase _phase = _Phase.roll;
  int _round = 1;
  int _turn = 0;
  int _active = 0;
  int? _roll;
  String? _pendingProperty;
  String _message = 'Tu turno: lanza el dado.';
  bool _busy = false;
  Timer? _botTimer;
  Timer? _eventTimer;
  Timer? _miniTimer;
  int _eventSeconds = 3;
  int _miniSeconds = 12;
  int _miniScore = 0;
  int _nonce = 20;
  final Set<int> _targets = <int>{0, 2, 5, 7, 10};

  _Player get player => _players[_active];
  bool get humanTurn => player.human;

  @override
  void dispose() {
    _botTimer?.cancel();
    _eventTimer?.cancel();
    _miniTimer?.cancel();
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
              : _phase == _Phase.minigameIntro || _phase == _Phase.minigame
              ? 'Evento especial'
              : 'Partida local',
        ),
        actions: <Widget>[
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      body: SafeArea(
        child: _phase == _Phase.results
            ? _results(theme)
            : _phase == _Phase.minigameIntro || _phase == _Phase.minigame
            ? _eventStage(theme)
            : _match(theme),
      ),
    );
  }

  Widget _match(ThemeData theme) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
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
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            if (_phase != _Phase.minigame)
              Chip(
                avatar: CircleAvatar(backgroundColor: player.color, radius: 8),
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
        const SizedBox(height: 10),
        _actions(),
      ],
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
          Expanded(child: intro ? _eventIntro(theme) : _minigameArena(theme)),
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
                          decoration: const BoxDecoration(
                            color: Color(0xFFFFD166),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.monetization_on_rounded,
                            color: Color(0xFF8B5E00),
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
                          'CAZA MONEDAS',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'Toca las monedas doradas y consigue el mejor premio.',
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
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.maxWidth / 5;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateX(-0.035),
            child: Stack(
              children: <Widget>[
                for (var i = 0; i < _config.board.length; i++) _tile(i, size),
                Positioned(
                  left: size * 1.03,
                  top: size * 1.03,
                  width: size * 2.94,
                  height: size * 2.94,
                  child: _center(),
                ),
                for (var i = 0; i < _players.length; i++) _token(i, size),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _tile(int index, double size) {
    final tile = _config.board[index];
    final coordinate = _coords[index];
    return Positioned(
      left: coordinate.dx * size + 2,
      top: coordinate.dy * size + 2,
      width: size - 4,
      height: size - 4,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _tileColor(tile),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: .24)),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x44000000),
              blurRadius: 5,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(_tileIcon(tile), color: Colors.white, size: size * .22),
              const SizedBox(height: 2),
              Text(
                _tileLabel(tile),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: max(7, size * .105),
                  height: .95,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _center() {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[Color(0xFF2B3568), Color(0xFF1A2145)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white12),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 12,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          const Icon(Icons.public, color: Color(0xFFFFD166), size: 38),
          const SizedBox(height: 5),
          const Text(
            'CASILLA\nCAOS',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              height: .9,
              letterSpacing: 1.6,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            _roll == null
                ? 'Compra. Cobra. Sabotea.'
                : 'Dado: ' + _roll.toString(),
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _token(int index, double size) {
    final item = _players[index];
    final coordinate = _coords[item.position];
    return AnimatedPositioned(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutBack,
      left: coordinate.dx * size + (index % 2) * size * .22 + size * .17,
      top: coordinate.dy * size + (index ~/ 2) * size * .22 + size * .17,
      width: size * .34,
      height: size * .42,
      child: Column(
        children: <Widget>[
          Container(
            width: size * .3,
            height: size * .3,
            decoration: BoxDecoration(
              color: item.color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 4,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Center(
              child: Text(
                (index + 1).toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          Container(
            width: size * .25,
            height: size * .06,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: .32),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _playersStrip(ThemeData theme) {
    return SizedBox(
      height: 78,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _players.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = _players[index];
          return Container(
            width: 128,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: item == player
                  ? item.color.withValues(alpha: .22)
                  : Colors.white.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: item == player ? item.color : Colors.white12,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    CircleAvatar(backgroundColor: item.color, radius: 6),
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
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  String.fromCharCode(36) +
                      item.cash.toString() +
                      '  •  ' +
                      item.properties.length.toString() +
                      ' negocios',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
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
    if (_phase == _Phase.moving)
      return _info('Moviendo ficha...', Icons.directions_run);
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
            onPressed: () => _decideProperty(false),
            child: const Text('Pasar'),
          ),
          FilledButton(
            onPressed: () => _decideProperty(true),
            child: const Text('Comprar'),
          ),
        ],
      );
    }
    if (_phase == _Phase.market) {
      return _decision('Mercado', 'Elige una ventaja pequena.', <Widget>[
        OutlinedButton(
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
            Text(text, style: const TextStyle(color: Colors.white70)),
          ],
        ),
      ),
    );
  }

  Widget _minigameArena(ThemeData theme) {
    return Card(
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
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFD166),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.monetization_on_rounded,
                    color: Color(0xFF8B5E00),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Caza monedas',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Text(
                  _miniSeconds.toString() + ' s',
                  style: const TextStyle(
                    color: Color(0xFFFFD166),
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            const Text(
              'Toca las monedas doradas. Todos juegan al mismo tiempo.',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: GridView.builder(
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 12,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.2,
                ),
                itemBuilder: (context, index) {
                  final active = _targets.contains(index);
                  return GestureDetector(
                    onTap: active ? () => _tapTarget(index) : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 130),
                      decoration: BoxDecoration(
                        color: active
                            ? const Color(0xFFFFD166)
                            : Colors.white.withValues(alpha: .07),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: active ? Colors.white : Colors.white10,
                        ),
                        boxShadow: active
                            ? const <BoxShadow>[
                                BoxShadow(
                                  color: Color(0x66FFD166),
                                  blurRadius: 10,
                                  spreadRadius: 1,
                                ),
                              ]
                            : null,
                      ),
                      child: active
                          ? const Icon(
                              Icons.monetization_on,
                              color: Color(0xFF8B5E00),
                              size: 30,
                            )
                          : const SizedBox.shrink(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Puntos: ' + _miniScore.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  'Premio max. 16',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
            TextButton(
              onPressed: _finishMinigame,
              child: const Text('Terminar minijuego'),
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
      _phase = _Phase.moving;
      _roll = value;
      _message = current.name + ' saco ' + value.toString() + '. Avanza...';
    });
    for (var step = 0; step < value; step++) {
      await Future<void>.delayed(const Duration(milliseconds: 155));
      if (!mounted) return;
      final crossed = current.position == _config.boardSize - 1;
      setState(() {
        current.position = (current.position + 1) % _config.boardSize;
        if (crossed) current.cash += _config.startBonus;
      });
    }
    if (!mounted) return;
    _busy = false;
    _resolveLanding(current);
  }

  void _resolveLanding(_Player current) {
    switch (_config.board[current.position]) {
      case StartTile():
        _message = current.name + ' esta en Inicio.';
        _finishTurn();
      case BusinessTile(:final propertyId):
        _business(current, propertyId);
      case EventTile():
        _event(current);
      case MarketTile():
        _market(current);
      case TaxTile(:final amount):
        _pay(current, amount);
        _message =
            current.name + ' pago ' + amount.toString() + ' de impuesto.';
        _finishTurn();
      case BonusTile(:final amount):
        current.cash += amount;
        _message = current.name + ' recibio un bono.';
        _finishTurn();
      case SabotageTile(:final amount):
        _sabotage(current, amount);
      case RestTile():
        _message = current.name + ' tomo un descanso.';
        _finishTurn();
    }
    if (mounted) setState(() {});
  }

  void _business(_Player current, String id) {
    final property = _properties[id]!;
    if (property.owner == null) {
      if (current.cash < property.definition.price) {
        _message = current.name + ' no puede comprar.';
        _finishTurn();
      } else if (current.human) {
        _pendingProperty = id;
        _phase = _Phase.property;
        _message = 'Puedes comprar ' + _propertyName(id) + '.';
      } else {
        if (_completes(current, id) ||
            current.cash - property.definition.price >= 15)
          _buy(current, property);
        _finishTurn();
      }
      return;
    }
    if (property.owner != current.id) {
      final owner = _players.firstWhere((item) => item.id == property.owner);
      final rent = _rent(property);
      _pay(current, rent, creditor: owner);
      _message =
          current.name +
          ' pago ' +
          rent.toString() +
          ' de renta a ' +
          owner.name +
          '.';
    } else {
      _message = current.name + ' visito su negocio.';
    }
    _finishTurn();
  }

  void _event(_Player current) {
    final event = _random.nextInt(4);
    if (event == 0) {
      current.cash += 8;
      _message = current.name + ' recibio una propina: +8.';
    } else if (event == 1) {
      _pay(current, 6);
      _message = current.name + ' tuvo un gasto: -6.';
    } else if (event == 2) {
      current.cash += 3;
      _message = current.name + ' encontro una propina: +3.';
    } else {
      _pay(current, 5);
      _message = current.name + ' pago una inspeccion: -5.';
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
      _message = current.name + ' se protegio.';
    } else {
      current.cash += 5;
      _message = current.name + ' recibio 5 monedas.';
    }
    _finishTurn();
  }

  void _sabotage(_Player current, int amount) {
    final targets = _players
        .where((item) => item != current && item.id != current.lastTarget)
        .toList();
    if (targets.isEmpty) {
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
      _message = 'Compraste ' + _propertyName(property.definition.id) + '.';
    } else {
      _message = 'Pasaste la oportunidad.';
    }
    _pendingProperty = null;
    _finishTurn();
  }

  void _decideMarket(bool protect) {
    if (protect) {
      player.protectedUntil = _round + 1;
      _message = 'Te proteges hasta la proxima ronda.';
    } else {
      player.cash += 5;
      _message = 'Recibiste 5 monedas.';
    }
    _finishTurn();
  }

  void _decideSabotage(_Player target) {
    _applySabotage(player, target, _config.sabotageAmount);
    _finishTurn();
  }

  void _finishTurn() {
    if (!mounted) return;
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
    _pendingProperty = null;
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
    _eventTimer?.cancel();
    _miniTimer?.cancel();
    _eventSeconds = 3;
    _phase = _Phase.minigameIntro;
    _message = 'Evento para todos: preparense.';
    setState(() {});
    _eventTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _phase != _Phase.minigameIntro) {
        timer.cancel();
      } else if (_eventSeconds <= 1) {
        timer.cancel();
        _beginMinigame();
      } else {
        setState(() => _eventSeconds--);
      }
    });
  }

  void _beginMinigame() {
    if (!mounted || _phase != _Phase.minigameIntro) return;
    _miniSeconds = 12;
    _miniScore = 0;
    _nonce = 20;
    _targets
      ..clear()
      ..addAll(<int>[0, 2, 5, 7, 10]);
    _phase = _Phase.minigame;
    _message = 'Minijuego: todos compiten por monedas.';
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

  void _tapTarget(int index) {
    if (_phase != _Phase.minigame) return;
    setState(() {
      _miniScore++;
      _targets.remove(index);
      var next = (_nonce * 7 + 3) % 12;
      _nonce++;
      while (_targets.contains(next)) next = (next + 1) % 12;
      _targets.add(next);
    });
  }

  void _finishMinigame() {
    if (_phase != _Phase.minigame) return;
    _miniTimer?.cancel();
    final scores = <String, int>{
      _players.first.id: min(100, _miniScore * 10),
      for (final item in _players.skip(1)) item.id: 40 + _random.nextInt(61),
    };
    final ranked = <_Player>[..._players]
      ..sort((a, b) => scores[b.id]!.compareTo(scores[a.id]!));
    const prizes = <int>[16, 11, 7, 4];
    for (var index = 0; index < ranked.length; index++) {
      ranked[index].cash += prizes[index];
      ranked[index].miniPoints += ranked.length - index;
    }
    _message =
        'Minijuego terminado: ganaste ' + _miniScore.toString() + ' puntos.';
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
    _phase = _Phase.results;
    setState(() {});
  }

  void _restart() {
    _botTimer?.cancel();
    _eventTimer?.cancel();
    _miniTimer?.cancel();
    setState(() {
      for (final item in _players) {
        item.position = 0;
        item.cash = _config.initialCash;
        item.properties.clear();
        item.miniPoints = 0;
        item.protectedUntil = null;
        item.lastTarget = null;
      }
      for (final item in _properties.values) item.owner = null;
      _round = 1;
      _turn = 0;
      _active = 0;
      _roll = null;
      _pendingProperty = null;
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
    _message = protectedTarget
        ? target.name + ' estaba protegido.'
        : actor.name + ' robo ' + stolen.toString() + ' a ' + target.name + '.';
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

  String _tileLabel(TileDefinition tile) {
    return switch (tile) {
      StartTile() => 'INICIO',
      BusinessTile(:final propertyId) => _propertyName(propertyId),
      EventTile() => 'EVENTO',
      MarketTile() => 'MERCADO',
      TaxTile() => 'IMPUESTO',
      BonusTile() => 'BONO',
      SabotageTile() => 'SABOTAJE',
      RestTile() => 'DESCANSO',
    };
  }

  IconData _tileIcon(TileDefinition tile) {
    return switch (tile) {
      StartTile() => Icons.flag,
      BusinessTile() => Icons.storefront,
      EventTile() => Icons.auto_awesome,
      MarketTile() => Icons.shopping_bag,
      TaxTile() => Icons.receipt_long,
      BonusTile() => Icons.card_giftcard,
      SabotageTile() => Icons.flash_on,
      RestTile() => Icons.coffee,
    };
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

  Color _districtColor(String district) {
    return switch (district) {
      'barrio' => const Color(0xFF3E8ED0),
      'centro' => const Color(0xFF9C67D5),
      'costa' => const Color(0xFF19A974),
      _ => const Color(0xFFD38B3B),
    };
  }
}
