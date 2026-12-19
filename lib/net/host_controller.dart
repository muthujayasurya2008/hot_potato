import 'dart:async';
import 'dart:math';

import '../engine/game_engine.dart';
import '../engine/models.dart';
import 'messages.dart';
import 'transport.dart';

/// Runs on the host phone. Receives transfer requests, picks exactly one
/// recipient, commits through [GameEngine.transfer], and answers privately.
/// Assumes Incoming.peerId == game playerId (established by the Hello handshake).
class HostController {
  HostController({
    required this.engine,
    required this.transport,
    required this.matchId,
    Random? rng,
  }) : _rng = rng ?? Random() {
    _sub = transport.incoming.listen(_onIncoming);
  }

  final GameEngine engine;
  final GameTransport transport;
  final String matchId;
  final Random _rng;
  late final StreamSubscription<Incoming> _sub;

  BombAssigned _assigned(Bomb b) => BombAssigned(
        bombId: b.id,
        version: b.version,
        mainRemainingMs: engine.remaining(b).inMilliseconds,
        holdRemainingMs: engine.holdRemaining(b)?.inMilliseconds,
      );

  /// Tell each initial holder, privately, that they hold a bomb.
  Future<void> announceHolders() async {
    for (final b in engine.bombs) {
      if (!b.exploded) await transport.send(b.holderId, _assigned(b));
    }
  }

  Future<void> _reject(String to, String txId, String why) =>
      transport.send(to, TransferReply(txId, false, why));

  Future<void> _onIncoming(Incoming i) async {
    final m = i.message;
    if (m is! TransferRequest) return;

    if (m.fromId != i.peerId) return _reject(i.peerId, m.txId, 'spoofed');
    if (m.matchId != matchId) return _reject(i.peerId, m.txId, 'wrong_match');
    final bomb = engine.bombById(m.bombId);
    if (bomb == null) return _reject(i.peerId, m.txId, 'unknown_bomb');

    final eligible = engine
        .eligibleRecipients(bomb)
        .where((p) => m.candidates.contains(p.id))
        .toList();
    if (eligible.isEmpty) return _reject(i.peerId, m.txId, 'no_eligible');

    final to = eligible[_rng.nextInt(eligible.length)];
    final result = engine.transfer(
      bombId: m.bombId,
      fromId: m.fromId,
      toId: to.id,
      expectedVersion: m.version,
      txId: m.txId,
    );
    if (result != TransferResult.ok) {
      return _reject(i.peerId, m.txId, result.name);
    }
    await transport.send(m.fromId, TransferReply(m.txId, true));
    await transport.send(to.id, _assigned(bomb));
  }

  Future<void> dispose() => _sub.cancel();
}
