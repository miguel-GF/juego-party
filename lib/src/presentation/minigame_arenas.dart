import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'minigames.dart';

typedef MinigameScoreChanged = void Function(int rawScore);
typedef MinigameInputRecorded = void Function(String action, double value);

class CoinHuntArena extends StatefulWidget {
  const CoinHuntArena({
    super.key,
    required this.seed,
    required this.onScoreChanged,
    required this.onInput,
    required this.onCue,
  });

  final int seed;
  final MinigameScoreChanged onScoreChanged;
  final MinigameInputRecorded onInput;
  final ValueChanged<MinigameCue> onCue;

  @override
  State<CoinHuntArena> createState() => _CoinHuntArenaState();
}

class _CoinHuntArenaState extends State<CoinHuntArena> {
  late final Random _random = Random(widget.seed);
  final Map<int, bool> _targets = <int, bool>{};
  int _score = 0;

  @override
  void initState() {
    super.initState();
    while (_targets.length < 5) {
      _addTarget(forceGold: _targets.isEmpty);
    }
  }

  void _addTarget({bool forceGold = false}) {
    var index = _random.nextInt(12);
    while (_targets.containsKey(index)) {
      index = (index + 1) % 12;
    }
    _targets[index] = !forceGold && _random.nextInt(4) == 0;
  }

  void _tap(int index) {
    final red = _targets.remove(index);
    if (red == null) return;
    setState(() {
      _score = max(0, _score + (red ? -1 : 1));
      _addTarget();
    });
    widget.onInput(red ? 'red_target' : 'gold_target', index / 11);
    widget.onScoreChanged(_score);
    widget.onCue(red ? MinigameCue.miss : MinigameCue.success);
  }

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      key: const ValueKey<String>('coin-hunt-arena'),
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
        final red = _targets[index];
        final active = red != null;
        final color = red == true
            ? const Color(0xFFFF5E7A)
            : const Color(0xFFFFD166);
        return GestureDetector(
          key: ValueKey<String>('coin-target-$index'),
          onTap: active ? () => _tap(index) : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOutBack,
            decoration: BoxDecoration(
              color: active ? color : Colors.white.withValues(alpha: .07),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: active ? Colors.white : Colors.white10),
              boxShadow: active
                  ? <BoxShadow>[
                      BoxShadow(
                        color: color.withValues(alpha: .42),
                        blurRadius: 12,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
            child: active
                ? Icon(
                    red == true
                        ? Icons.dangerous_rounded
                        : Icons.monetization_on_rounded,
                    color: red == true ? Colors.white : const Color(0xFF8B5E00),
                    size: 30,
                  )
                : const SizedBox.shrink(),
          ),
        );
      },
    );
  }
}

class PerfectBrakeArena extends StatefulWidget {
  const PerfectBrakeArena({
    super.key,
    required this.seed,
    required this.onScoreChanged,
    required this.onInput,
    required this.onCue,
    required this.onFinished,
  });

  final int seed;
  final MinigameScoreChanged onScoreChanged;
  final MinigameInputRecorded onInput;
  final ValueChanged<MinigameCue> onCue;
  final VoidCallback onFinished;

  @override
  State<PerfectBrakeArena> createState() => _PerfectBrakeArenaState();
}

class _PerfectBrakeArenaState extends State<PerfectBrakeArena>
    with SingleTickerProviderStateMixin {
  late final Random _random = Random(widget.seed);
  late final AnimationController _controller = AnimationController(vsync: this);
  Timer? _transitionTimer;
  int _round = 0;
  int _score = 0;
  double _target = .5;
  double _targetWidth = .2;
  bool _stopped = false;
  int _lastPoints = 0;

  @override
  void initState() {
    super.initState();
    _startRound();
  }

  void _startRound() {
    _targetWidth = .22 - _round * .018;
    _target = .18 + _random.nextDouble() * .64;
    _stopped = false;
    _lastPoints = 0;
    _controller.duration = Duration(milliseconds: 1450 - _round * 140);
    _controller.value = _round.isEven ? 0 : 1;
    _controller.repeat(reverse: true);
    if (mounted) setState(() {});
  }

  void _stop() {
    if (_stopped) return;
    _controller.stop();
    final position = _controller.value;
    final distance = (position - _target).abs();
    final points = (20 * (1 - distance / .5)).round().clamp(0, 20);
    setState(() {
      _stopped = true;
      _lastPoints = points;
      _score += points;
    });
    widget.onInput('brake', position);
    widget.onScoreChanged(_score);
    widget.onCue(points >= 19 ? MinigameCue.perfect : MinigameCue.success);
    _transitionTimer = Timer(const Duration(milliseconds: 750), () {
      if (!mounted) return;
      _round++;
      if (_round >= 5) {
        widget.onFinished();
      } else {
        _startRound();
      }
    });
  }

  @override
  void dispose() {
    _transitionTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey<String>('perfect-brake-arena'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Text(
          'INTENTO ${_round + 1} DE 5',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 26),
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                return SizedBox(
                  height: 76,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: <Widget>[
                      Positioned(
                        left: 0,
                        right: 0,
                        child: Container(
                          height: 20,
                          decoration: BoxDecoration(
                            color: Colors.white12,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white24),
                          ),
                        ),
                      ),
                      Positioned(
                        left: (_target - _targetWidth / 2) * width,
                        width: _targetWidth * width,
                        child: Container(
                          height: 30,
                          decoration: BoxDecoration(
                            color: const Color(0xFF54E1FF),
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: const <BoxShadow>[
                              BoxShadow(
                                color: Color(0x6654E1FF),
                                blurRadius: 15,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: (_controller.value * (width - 18)),
                        child: Container(
                          width: 18,
                          height: 58,
                          decoration: BoxDecoration(
                            color: _stopped
                                ? Colors.white
                                : const Color(0xFFFF5E7A),
                            borderRadius: BorderRadius.circular(9),
                            boxShadow: const <BoxShadow>[
                              BoxShadow(color: Colors.black45, blurRadius: 8),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
        const SizedBox(height: 22),
        SizedBox(
          width: 190,
          height: 54,
          child: FilledButton.icon(
            key: const ValueKey<String>('brake-button'),
            onPressed: _stopped ? null : _stop,
            icon: const Icon(Icons.pan_tool_alt_rounded),
            label: const Text('¡FRENAR!'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFF5E7A),
              foregroundColor: Colors.white,
              textStyle: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ),
        const SizedBox(height: 14),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: _stopped
              ? Text(
                  _lastPoints >= 19 ? '¡PERFECTO! +20' : '+$_lastPoints puntos',
                  key: ValueKey<int>(_lastPoints),
                  style: TextStyle(
                    color: _lastPoints >= 19
                        ? const Color(0xFFFFD166)
                        : Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                )
              : const Text(
                  'Toca cuando estes en la zona azul',
                  style: TextStyle(color: Colors.white70),
                ),
        ),
      ],
    );
  }
}

class FlashMemoryArena extends StatefulWidget {
  const FlashMemoryArena({
    super.key,
    required this.seed,
    required this.onScoreChanged,
    required this.onInput,
    required this.onCue,
    required this.onFinished,
  });

  final int seed;
  final MinigameScoreChanged onScoreChanged;
  final MinigameInputRecorded onInput;
  final ValueChanged<MinigameCue> onCue;
  final VoidCallback onFinished;

  @override
  State<FlashMemoryArena> createState() => _FlashMemoryArenaState();
}

class _FlashMemoryArenaState extends State<FlashMemoryArena> {
  late final List<List<int>> _sequences = _buildSequences(widget.seed);
  Timer? _sequenceTimer;
  Timer? _transitionTimer;
  int _round = 0;
  int _inputIndex = 0;
  int _score = 0;
  int? _highlighted;
  int? _wrongCell;
  bool _accepting = false;

  static List<List<int>> _buildSequences(int seed) {
    final random = Random(seed);
    return List<List<int>>.generate(5, (round) {
      final sequence = <int>[];
      while (sequence.length < round + 2) {
        final value = random.nextInt(9);
        if (sequence.isEmpty || sequence.last != value) sequence.add(value);
      }
      return sequence;
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showSequence());
  }

  void _showSequence() {
    if (!mounted || _round >= _sequences.length) return;
    _accepting = false;
    _inputIndex = 0;
    _wrongCell = null;
    var cursor = -1;
    _sequenceTimer?.cancel();
    _sequenceTimer = Timer.periodic(const Duration(milliseconds: 340), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        cursor++;
        _highlighted = cursor.isEven ? _sequences[_round][cursor ~/ 2] : null;
      });
      if (cursor >= _sequences[_round].length * 2 - 1) {
        timer.cancel();
        _transitionTimer = Timer(const Duration(milliseconds: 380), () {
          if (!mounted) return;
          setState(() {
            _highlighted = null;
            _accepting = true;
          });
        });
      }
    });
  }

  void _tap(int index) {
    if (!_accepting) return;
    widget.onInput('memory_cell', index / 8);
    final expected = _sequences[_round][_inputIndex];
    if (index != expected) {
      setState(() {
        _accepting = false;
        _wrongCell = index;
      });
      widget.onCue(MinigameCue.miss);
      _transitionTimer = Timer(const Duration(milliseconds: 650), _nextRound);
      return;
    }
    _score += 5;
    _inputIndex++;
    widget.onScoreChanged(_score);
    widget.onCue(MinigameCue.success);
    setState(() => _highlighted = index);
    _transitionTimer?.cancel();
    _transitionTimer = Timer(const Duration(milliseconds: 160), () {
      if (!mounted) return;
      setState(() => _highlighted = null);
    });
    if (_inputIndex == _sequences[_round].length) {
      _accepting = false;
      _transitionTimer?.cancel();
      _transitionTimer = Timer(const Duration(milliseconds: 550), _nextRound);
    }
  }

  void _nextRound() {
    if (!mounted) return;
    _round++;
    if (_round >= _sequences.length) {
      widget.onFinished();
    } else {
      setState(() {});
      _showSequence();
    }
  }

  @override
  void dispose() {
    _sequenceTimer?.cancel();
    _transitionTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey<String>('flash-memory-arena'),
      children: <Widget>[
        Text(
          'SECUENCIA ${_round + 1} DE 5  •  ${_accepting ? 'TU TURNO' : 'OBSERVA'}',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: GridView.builder(
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 9,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemBuilder: (context, index) {
              final lit = _highlighted == index;
              final wrong = _wrongCell == index;
              return GestureDetector(
                key: ValueKey<String>('memory-cell-$index'),
                onTap: _accepting ? () => _tap(index) : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 110),
                  decoration: BoxDecoration(
                    color: wrong
                        ? const Color(0xFFFF5E7A)
                        : lit
                        ? const Color(0xFFB98CFF)
                        : Colors.white.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: lit || wrong ? Colors.white : Colors.white12,
                      width: lit || wrong ? 2 : 1,
                    ),
                    boxShadow: lit
                        ? const <BoxShadow>[
                            BoxShadow(
                              color: Color(0x88B98CFF),
                              blurRadius: 18,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    wrong ? Icons.close_rounded : Icons.bolt_rounded,
                    color: lit || wrong ? Colors.white : Colors.white10,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
