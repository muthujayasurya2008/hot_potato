import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'models.dart';

/// Host-authoritative game logic. No UI and no Bluetooth in here: a transport
/// (practice buttons today, BLE later) just calls [transfer].
class GameEngine extends ChangeNotifier {
  GameEngine({Random? rng, DateTime Function()? clock})
      : _rng = rng ?? Random(),
        now = clock ?? DateTime.now;

  final Random _rng;
  final DateTime Function() now;
  Timer? _timer;
  final Set<String> _processed = {};

  List<Player> players = [];
  List<Bomb> bombs = [];
  MatchType matchType = MatchType.classic;
  MatchStatus status = MatchStatus.waiting;
  int holdSeconds = 10;
  Duration transferCooldown = const Duration(milliseconds: 1500);

  /// Returns an error message, or null when the match started.
  String? start({
    required List<Player> roster,
    required MatchType type,
    int minSeconds = 30,
    int maxSeconds = 60,
    int holdLimitSeconds = 10,
  }) {
    final needed = type == MatchType.double ? 3 : 2;
    if (roster.length < needed) return 'Need at least $needed players';

    players = List.of(roster);
    matchType = type;
    holdSeconds = holdLimitSeconds;
    bombs = [];
    _processed.clear();

    final pool = List.of(players)..shuffle(_rng);
    final count = type == MatchType.double ? 2 : 1;
    final t = now();
    for (var i = 0; i < count; i++) {
      final extra =
          maxSeconds > minSeconds ? _rng.nextInt(maxSeconds - minSeconds + 1) : 0;
      bombs.add(Bomb(
        id: 'b${i + 1}',
        holderId: pool[i].id,
        deadline: t.add(Duration(seconds: minSeconds + extra)),
        holdingDeadline: type == MatchType.invisible
            ? t.add(Duration(seconds: holdSeconds))
            : null,
      ));
    }
    status = MatchStatus.running;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) => tick());
    notifyListeners();
    return null;
  }

  Bomb? bombById(String id) => _bomb(id);

  Player playerById(String id) => players.firstWhere((p) => p.id == id);

  Bomb? _bomb(String id) {
    for (final b in bombs) {
      if (b.id == id) return b;
    }
    return null;
  }

  Duration remaining(Bomb b) {
    final d = b.deadline.difference(now());
    return d.isNegative ? Duration.zero : d;
  }

  Duration? holdRemaining(Bomb b) {
    final h = b.holdingDeadline;
    if (h == null) return null;
    final d = h.difference(now());
    return d.isNegative ? Duration.zero : d;
  }

  bool holdsLiveBomb(String playerId) =>
      bombs.any((b) => !b.exploded && b.holderId == playerId);

  List<Player> eligibleRecipients(Bomb b) => players
      .where((p) => p.id != b.holderId && !holdsLiveBomb(p.id))
      .toList();

  TransferResult transfer({
    required String bombId,
    required String fromId,
    required String toId,
    required int expectedVersion,
    required String txId,
  }) {
    if (status != MatchStatus.running) return TransferResult.matchNotRunning;
    if (_processed.contains(txId)) return TransferResult.duplicate;
    final bomb = _bomb(bombId);
    if (bomb == null) return TransferResult.unknownBomb;
    if (bomb.exploded) return TransferResult.matchNotRunning;
    if (bomb.holderId != fromId) return TransferResult.notHolder;
    if (bomb.version != expectedVersion) return TransferResult.staleVersion;
    final cd = bomb.cooldownUntil;
    if (cd != null && now().isBefore(cd)) return TransferResult.cooldown;
    final ok = eligibleRecipients(bomb).any((p) => p.id == toId);
    if (!ok) return TransferResult.ineligible;

    _processed.add(txId);
    bomb.holderId = toId;
    bomb.version++;
    bomb.cooldownUntil = now().add(transferCooldown);
    bomb.needsTransfer = false;
    if (matchType == MatchType.invisible) {
      bomb.holdingDeadline = now().add(Duration(seconds: holdSeconds));
    }
    notifyListeners();
    return TransferResult.ok;
  }

  /// Advances timers. Public so tests can drive it with a fake clock.
  void tick() {
    if (status != MatchStatus.running) return;
    final t = now();
    for (final b in bombs) {
      if (b.exploded) continue;
      if (!t.isBefore(b.deadline)) {
        b.exploded = true;
        b.loserId = b.holderId;
        continue;
      }
      final h = b.holdingDeadline;
      if (h != null && !t.isBefore(h)) b.needsTransfer = true;
    }
    if (bombs.every((b) => b.exploded)) {
      status = MatchStatus.finished;
      _timer?.cancel();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
