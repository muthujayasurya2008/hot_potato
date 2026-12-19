enum MatchType { classic, double, invisible }

enum MatchStatus { waiting, running, finished }

enum TransferResult {
  ok,
  matchNotRunning,
  unknownBomb,
  notHolder,
  staleVersion,
  duplicate,
  cooldown,
  ineligible,
}

extension MatchTypeInfo on MatchType {
  String get title => switch (this) {
        MatchType.classic => 'Classic Bomb',
        MatchType.double => 'Double Bomb',
        MatchType.invisible => 'Invisible Bomb',
      };

  String get summary => switch (this) {
        MatchType.classic =>
          'One bomb, one shared countdown. Whoever holds it at zero loses.',
        MatchType.double =>
          'Two bombs with independent timers. Needs 3+ players.',
        MatchType.invisible =>
          'Secret holder, silent transfers, 10 s holding limit.',
      };
}

class Player {
  const Player(this.id, this.name);
  final String id;
  final String name;
}

class Bomb {
  Bomb({
    required this.id,
    required this.holderId,
    required this.deadline,
    this.holdingDeadline,
  });

  final String id;
  String holderId;
  int version = 0;
  DateTime deadline;
  DateTime? holdingDeadline; // Invisible Bomb only
  DateTime? cooldownUntil;
  bool needsTransfer = false; // holding limit expired, still searching
  bool exploded = false;
  String? loserId;
}
