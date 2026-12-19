import 'messages.dart';

class Incoming {
  const Incoming(this.peerId, this.message);

  /// Game playerId of the sender (after the Hello handshake).
  final String peerId;
  final GameMessage message;
}

class NearbyPeer {
  const NearbyPeer(this.peerId, this.rssi, this.seenAt);
  final String peerId;
  final int rssi;
  final DateTime seenAt;
}

/// The only thing game logic knows about the radio. Implementations:
/// LoopbackTransport (tests / practice) and, next, a BLE transport.
abstract class GameTransport {
  String get localId;
  Stream<Incoming> get incoming;
  Stream<NearbyPeer> get nearby;
  Future<void> start();
  Future<void> stop();
  Future<void> send(String peerId, GameMessage message);
}
