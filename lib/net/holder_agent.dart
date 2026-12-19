import 'dart:async';

import 'messages.dart';
import 'proximity.dart';
import 'transport.dart';

/// Runs on every player's phone. While this phone holds a bomb it watches
/// proximity and asks the host to transfer. Call [tick] about every 250 ms.
class HolderAgent {
  HolderAgent({
    required this.playerId,
    required this.hostId,
    required this.matchId,
    required this.transport,
    required this.detector,
    DateTime Function()? clock,
    this.detectionWindow = const Duration(milliseconds: 1500),
    this.pendingTimeout = const Duration(seconds: 3),
  }) : now = clock ?? DateTime.now {
    _inSub = transport.incoming.listen(_onIncoming);
    _nearSub = transport.nearby
        .listen((n) => detector.add(n.peerId, n.rssi, n.seenAt));
  }

  final String playerId;
  final String hostId;
  final String matchId;
  final GameTransport transport;
  final ProximityDetector detector;
  final DateTime Function() now;

  /// After the first close peer appears, wait this long so several nearby
  /// players can be collected into one request.
  final Duration detectionWindow;
  final Duration pendingTimeout;

  String? bombId;
  int version = 0;
  DateTime? mainDeadline;
  DateTime? holdDeadline;

  bool get isHolder => bombId != null;

  String? _pendingTx;
  DateTime? _pendingSince;
  DateTime? _firstCloseAt;
  int _txCounter = 0;
  late final StreamSubscription<Incoming> _inSub;
  late final StreamSubscription<NearbyPeer> _nearSub;

  void _onIncoming(Incoming i) {
    final m = i.message;
    if (m is BombAssigned) {
      final t = now();
      bombId = m.bombId;
      version = m.version;
      mainDeadline = t.add(Duration(milliseconds: m.mainRemainingMs));
      holdDeadline = m.holdRemainingMs == null
          ? null
          : t.add(Duration(milliseconds: m.holdRemainingMs!));
      _pendingTx = null;
      _firstCloseAt = null;
      detector.reset(); // avoid instant bounce-back
    } else if (m is TransferReply && m.txId == _pendingTx) {
      _pendingTx = null;
      _firstCloseAt = null;
      if (m.accepted) {
        bombId = null; // silent: no sound, vibration or banner
        mainDeadline = null;
        holdDeadline = null;
      }
    }
  }

  Future<void> tick() async {
    if (!isHolder) return;
    final t = now();

    if (_pendingTx != null) {
      if (t.difference(_pendingSince!) < pendingTimeout) return;
      _pendingTx = null; // host never answered; allow a retry
    }

    final close = detector.closePeers(t);
    if (close.isEmpty) {
      _firstCloseAt = null;
      return;
    }
    _firstCloseAt ??= t;
    if (t.difference(_firstCloseAt!) < detectionWindow) return;

    final txId = '$playerId-${t.microsecondsSinceEpoch}-${_txCounter++}';
    _pendingTx = txId;
    _pendingSince = t;
    await transport.send(
      hostId,
      TransferRequest(
        matchId: matchId,
        bombId: bombId!,
        fromId: playerId,
        candidates: close,
        version: version,
        txId: txId,
      ),
    );
  }

  Future<void> dispose() async {
    await _inSub.cancel();
    await _nearSub.cancel();
  }
}
