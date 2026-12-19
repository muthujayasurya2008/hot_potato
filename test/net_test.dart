import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_potato/engine/game_engine.dart';
import 'package:hot_potato/engine/models.dart';
import 'package:hot_potato/net/holder_agent.dart';
import 'package:hot_potato/net/host_controller.dart';
import 'package:hot_potato/net/loopback_transport.dart';
import 'package:hot_potato/net/messages.dart';
import 'package:hot_potato/net/proximity.dart';

Future<void> pump() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('messages survive an encode/decode round trip', () {
    const msgs = <GameMessage>[
      Hello('p1', 'ROOM1'),
      TransferRequest(
          matchId: 'm',
          bombId: 'b1',
          fromId: 'p1',
          candidates: ['p2', 'p3'],
          version: 2,
          txId: 'x'),
      TransferReply('x', false, 'cooldown'),
      BombAssigned(
          bombId: 'b1', version: 3, mainRemainingMs: 5000, holdRemainingMs: 9000),
    ];
    for (final m in msgs) {
      expect(GameMessage.decode(m.encode()).toJson(), m.toJson());
    }
  });

  group('ProximityDetector', () {
    final t0 = DateTime(2026, 1, 1);
    DateTime at(int ms) => t0.add(Duration(milliseconds: ms));

    test('needs a sustained close median', () {
      final d = ProximityDetector();
      for (var ms = 0; ms <= 500; ms += 250) {
        d.add('p', -50, at(ms));
      }
      expect(d.isClose('p', at(500)), isFalse);
      for (var ms = 750; ms <= 1500; ms += 250) {
        d.add('p', -50, at(ms));
      }
      expect(d.isClose('p', at(1500)), isTrue);
    });

    test('one noisy spike does not break closeness', () {
      final d = ProximityDetector();
      final values = [-50, -50, -90, -50, -50, -50, -50];
      for (var i = 0; i < values.length; i++) {
        d.add('p', values[i], at(i * 250));
      }
      expect(d.isClose('p', at(1500)), isTrue);
    });

    test('far peers and stale peers are not close', () {
      final d = ProximityDetector();
      for (var ms = 0; ms <= 2000; ms += 250) {
        d.add('far', -80, at(ms));
        d.add('near', -45, at(ms));
      }
      expect(d.isClose('far', at(2000)), isFalse);
      expect(d.isClose('near', at(2000)), isTrue);
      expect(d.isClose('near', at(9000)), isFalse); // not heard for 7 s
    });
  });

  test('host + holder over loopback: exactly one recipient is chosen', () async {
    var clock = DateTime(2026, 1, 1);
    DateTime now() => clock;

    final engine = GameEngine(rng: Random(2), clock: now);
    addTearDown(engine.dispose);
    const roster = [Player('a', 'A'), Player('b', 'B'), Player('c', 'C')];
    expect(
      engine.start(
          roster: roster, type: MatchType.classic, minSeconds: 30, maxSeconds: 30),
      isNull,
    );

    final hub = LoopbackHub();
    final hostT = LoopbackTransport('host', hub);
    final nodes = {for (final p in roster) p.id: LoopbackTransport(p.id, hub)};
    final host = HostController(
        engine: engine, transport: hostT, matchId: 'm1', rng: Random(3));
    final agents = {
      for (final p in roster)
        p.id: HolderAgent(
          playerId: p.id,
          hostId: 'host',
          matchId: 'm1',
          transport: nodes[p.id]!,
          detector: ProximityDetector(),
          clock: now,
        ),
    };

    await host.announceHolders();
    await pump();

    final bomb = engine.bombs.first;
    final holder = bomb.holderId;
    expect(agents[holder]!.isHolder, isTrue);
    expect(agents.values.where((a) => a.isHolder).length, 1);

    final others = roster.map((p) => p.id).where((id) => id != holder).toList();
    for (var step = 0; step < 14; step++) {
      clock = clock.add(const Duration(milliseconds: 500));
      for (final o in others) {
        nodes[holder]!.simulateNearby(o, -45, clock);
      }
      await pump();
      await agents[holder]!.tick();
      await pump();
    }

    expect(bomb.version, 1); // exactly one committed transfer
    expect(bomb.holderId, isNot(holder));
    expect(agents[holder]!.isHolder, isFalse);
    expect(agents[bomb.holderId]!.isHolder, isTrue);
    expect(agents.values.where((a) => a.isHolder).length, 1);
  });
}
