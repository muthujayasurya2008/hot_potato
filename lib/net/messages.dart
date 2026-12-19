import 'dart:convert';
import 'dart:typed_data';

/// Wire messages. Compact JSON in UTF-8. NOTE: the default BLE MTU leaves only
/// ~20 payload bytes, so the BLE transport must request a larger MTU (e.g. 247+)
/// or fragment. Timers travel as *remaining milliseconds*, never absolute times,
/// so phone clocks never need to agree.
sealed class GameMessage {
  const GameMessage();

  Map<String, dynamic> toJson();

  Uint8List encode() => Uint8List.fromList(utf8.encode(jsonEncode(toJson())));

  static GameMessage decode(Uint8List bytes) {
    final m = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    return switch (m['t']) {
      'hello' => Hello(m['p'] as String, m['r'] as String),
      'req' => TransferRequest(
          matchId: m['m'] as String,
          bombId: m['b'] as String,
          fromId: m['f'] as String,
          candidates: List<String>.from(m['c'] as List),
          version: m['v'] as int,
          txId: m['x'] as String,
        ),
      'rep' => TransferReply(
          m['x'] as String, m['ok'] as bool, m['why'] as String?),
      'bomb' => BombAssigned(
          bombId: m['b'] as String,
          version: m['v'] as int,
          mainRemainingMs: m['mr'] as int,
          holdRemainingMs: m['hr'] as int?,
        ),
      _ => throw FormatException('Unknown message type: ${m['t']}'),
    };
  }
}

/// Identity handshake: binds a BLE peer to a random game playerId.
class Hello extends GameMessage {
  const Hello(this.playerId, this.roomId);
  final String playerId;
  final String roomId;
  @override
  Map<String, dynamic> toJson() => {'t': 'hello', 'p': playerId, 'r': roomId};
}

/// Holder -> host. Lists every peer the holder currently sees as "very close";
/// the host (not the holder) chooses the single recipient.
class TransferRequest extends GameMessage {
  const TransferRequest({
    required this.matchId,
    required this.bombId,
    required this.fromId,
    required this.candidates,
    required this.version,
    required this.txId,
  });
  final String matchId;
  final String bombId;
  final String fromId;
  final List<String> candidates;
  final int version;
  final String txId;
  @override
  Map<String, dynamic> toJson() => {
        't': 'req',
        'm': matchId,
        'b': bombId,
        'f': fromId,
        'c': candidates,
        'v': version,
        'x': txId,
      };
}

/// Host -> holder. Deliberately does NOT say who received the bomb.
class TransferReply extends GameMessage {
  const TransferReply(this.txId, this.accepted, [this.reason]);
  final String txId;
  final bool accepted;
  final String? reason;
  @override
  Map<String, dynamic> toJson() =>
      {'t': 'rep', 'x': txId, 'ok': accepted, 'why': reason};
}

/// Host -> new holder only (private state).
class BombAssigned extends GameMessage {
  const BombAssigned({
    required this.bombId,
    required this.version,
    required this.mainRemainingMs,
    this.holdRemainingMs,
  });
  final String bombId;
  final int version;
  final int mainRemainingMs;
  final int? holdRemainingMs;
  @override
  Map<String, dynamic> toJson() => {
        't': 'bomb',
        'b': bombId,
        'v': version,
        'mr': mainRemainingMs,
        'hr': holdRemainingMs,
      };
}
