import 'package:flutter/material.dart';

/// The temporary modes used by the travel-party vertical slice.
enum TravelRoundMode { freeForAll, twoVsTwo, threeVsOne }

class TravelDestination {
  const TravelDestination({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.memoryName,
    required this.icon,
    required this.accent,
    required this.boardPosition,
    required this.eventLine,
  });

  final String id;
  final String name;
  final String subtitle;
  final String memoryName;
  final IconData icon;
  final Color accent;
  final int boardPosition;
  final String eventLine;
}

class TravelTeamAssignment {
  const TravelTeamAssignment({
    required this.teamByPlayer,
    required this.soloPlayerId,
  });

  final Map<String, int> teamByPlayer;
  final String? soloPlayerId;

  int teamOf(String playerId) => teamByPlayer[playerId] ?? 0;
}

class PostcardMoment {
  const PostcardMoment({
    required this.round,
    required this.destination,
    required this.caption,
    required this.sticker,
    required this.score,
  });

  final int round;
  final TravelDestination destination;
  final String caption;
  final IconData sticker;
  final int score;
}

class TravelRoundSnapshot {
  const TravelRoundSnapshot({
    required this.round,
    required this.totalRounds,
    required this.mode,
    required this.destinations,
    required this.selectedDestinationByPlayer,
    required this.assignment,
    this.postcard,
  });

  final int round;
  final int totalRounds;
  final TravelRoundMode mode;
  final List<TravelDestination> destinations;
  final Map<String, String> selectedDestinationByPlayer;
  final TravelTeamAssignment assignment;
  final PostcardMoment? postcard;
}
