import 'dart:ui' as ui;

/// Marker used by the renderer. It is intentionally independent of domain
/// tile classes so a future board can come from a content pack.
enum BoardVisualMarker {
  none,
  start,
  attraction,
  ticket,
  photo,
  festival,
  business,
  event,
  market,
  tax,
  bonus,
  sabotage,
  rest,
}

/// Controls how much of the board is visible during a turn.
///
/// [overview] preserves the original fixed composition. [dynamic] follows the
/// active character and changes its framing according to [BoardCameraStage].
enum BoardCameraMode { overview, dynamic }

enum BoardCameraStage { turn, moving, resolving }

enum BoardAvatarReaction { idle, happy, upset, shocked, protected }

enum BoardSceneEffectKind { none, coins, impact, shield, celebration }

class BoardSceneEffect {
  const BoardSceneEffect({
    required this.sequence,
    required this.kind,
    this.sourcePlayerId,
    this.targetPlayerId,
    this.amount,
  });

  final int sequence;
  final BoardSceneEffectKind kind;
  final String? sourcePlayerId;
  final String? targetPlayerId;
  final int? amount;
}

class BoardVisualTile {
  const BoardVisualTile({
    required this.gridPosition,
    required this.color,
    this.marker = BoardVisualMarker.none,
  });

  final ui.Offset gridPosition;
  final ui.Color color;
  final BoardVisualMarker marker;
}

class BoardVisualPlayer {
  const BoardVisualPlayer({
    required this.id,
    required this.position,
    required this.color,
    this.seat = 0,
    this.characterId = 'spark',
    this.skinId = 'default',
    this.reaction = BoardAvatarReaction.idle,
  });

  final String id;
  final int position;
  final ui.Color color;
  final int seat;
  final String characterId;
  final String skinId;
  final BoardAvatarReaction reaction;
}

class BoardVisualSnapshot {
  BoardVisualSnapshot({
    required List<BoardVisualPlayer> players,
    this.roll,
    this.activePlayerId,
    this.cameraMode = BoardCameraMode.overview,
    this.cameraStage = BoardCameraStage.turn,
    this.effect,
  }) : players = List<BoardVisualPlayer>.unmodifiable(players);

  final List<BoardVisualPlayer> players;
  final int? roll;
  final String? activePlayerId;
  final BoardCameraMode cameraMode;
  final BoardCameraStage cameraStage;
  final BoardSceneEffect? effect;
}

class BoardVisualConfig {
  BoardVisualConfig({
    required List<BoardVisualTile> tiles,
    required List<ui.Offset> path,
    this.centerGrid = const ui.Offset(2, 2),
    this.background = const ui.Color(0xFF0D1430),
    this.deckShadow = const ui.Color(0x66000000),
    this.centerTop = const ui.Color(0xFF313E78),
    this.centerSide = const ui.Color(0xFF202A56),
    this.title = 'CASILLA',
    this.subtitle = 'CAOS',
    this.stepX = 48,
    this.stepY = 26,
    this.scaleBaseline = 430,
    this.tileHalfWidth = 35,
    this.tileHalfHeight = 19,
    this.tileElevation = 9,
    this.centerHalfWidth = 92,
    this.centerHalfHeight = 49,
    this.centerElevation = 10,
    this.deckWidth = 410,
    this.deckHeight = 245,
  }) : tiles = List<BoardVisualTile>.unmodifiable(tiles),
       path = List<ui.Offset>.unmodifiable(path);

  final List<BoardVisualTile> tiles;
  final List<ui.Offset> path;
  final ui.Offset centerGrid;
  final ui.Color background;
  final ui.Color deckShadow;
  final ui.Color centerTop;
  final ui.Color centerSide;
  final String title;
  final String subtitle;
  final double stepX;
  final double stepY;
  final double scaleBaseline;
  final double tileHalfWidth;
  final double tileHalfHeight;
  final double tileElevation;
  final double centerHalfWidth;
  final double centerHalfHeight;
  final double centerElevation;
  final double deckWidth;
  final double deckHeight;

  static const List<ui.Offset> standardPerimeter = <ui.Offset>[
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
}
