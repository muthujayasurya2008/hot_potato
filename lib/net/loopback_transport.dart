import 'dart:async';

import 'messages.dart';
import 'transport.dart';

/// In-memory network for tests. Messages are encoded and decoded on the way,
/// so serialisation is exercised too.
class LoopbackHub {
  final Map<String, LoopbackTransport> nodes = {};
}

class LoopbackTransport implements GameTransport {
  LoopbackTransport(this.localId, this.hub) {
    hub.nodes[localId] = this;
  }

  @override
  final String localId;
  final LoopbackHub hub;
  final _in = StreamController<Incoming>.broadcast();
  final _near = StreamController<NearbyPeer>.broadcast();

  @override
  Stream<Incoming> get incoming => _in.stream;

  @override
  Stream<NearbyPeer> get nearby => _near.stream;

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {
    hub.nodes.remove(localId);
    await _in.close();
    await _near.close();
  }

  @override
  Future<void> send(String peerId, GameMessage message) async {
    final target = hub.nodes[peerId];
    if (target == null) return;
    target._in.add(Incoming(localId, GameMessage.decode(message.encode())));
  }

  /// Test helper: pretend the radio just saw [peerId] at [rssi].
  void simulateNearby(String peerId, int rssi, DateTime at) =>
      _near.add(NearbyPeer(peerId, rssi, at));
}
