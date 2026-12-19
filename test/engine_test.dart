import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_potato/engine/game_engine.dart';
import 'package:hot_potato/engine/models.dart';

void main() {
  late DateTime clock;
  late GameEngine engine;
  const roster = [Player('a', 'A'), Player('b', 'B'), Player('c', 'C')];

  void begin(MatchType t) {
    clock = DateTime(2026, 1, 1);
    engine = GameEngine(rng: Random(1), clock: () => clock);
    expect(
      engine.start(
          roster: roster, type: t, minSeconds: 30, maxSeconds: 30),
      isNull,
    );
  }

  String other(Bomb b) =>
      engine.eligibleRecipients(b).first.id;

  tearDown(() => engine.dispose());

  test('one transfer gives exactly one ownership change; replay rejected', () {
    begin(MatchType.classic);
    final b = engine.bombs.first;
    final from = b.holderId;
    final to = other(b);
    expect(
      engine.transfer(
          bombId: b.id, fromId: from, toId: to, expectedVersion: 0, txId: 't1'),
      TransferResult.ok,
    );
    expect(b.version, 1);
    expect(
      engine.transfer(
          bombId: b.id, fromId: from, toId: to, expectedVersion: 0, txId: 't1'),
      TransferResult.duplicate,
    );
    expect(b.holderId, to);
  });

  test('stale version and wrong holder are rejected', () {
    begin(MatchType.classic);
    final b = engine.bombs.first;
    final notHolder = other(b);
    expect(
      engine.transfer(
          bombId: b.id,
          fromId: notHolder,
          toId: b.holderId,
          expectedVersion: 0,
          txId: 'x'),
      TransferResult.notHolder,
    );
    expect(
      engine.transfer(
          bombId: b.id,
          fromId: b.holderId,
          toId: notHolder,
          expectedVersion: 5,
          txId: 'y'),
      TransferResult.staleVersion,
    );
  });

  test('cooldown blocks ping-pong', () {
    begin(MatchType.classic);
    final b = engine.bombs.first;
    final first = b.holderId;
    final second = other(b);
    engine.transfer(
        bombId: b.id,
        fromId: first,
        toId: second,
        expectedVersion: 0,
        txId: '1');
    expect(
      engine.transfer(
          bombId: b.id,
          fromId: second,
          toId: first,
          expectedVersion: 1,
          txId: '2'),
      TransferResult.cooldown,
    );
    clock = clock.add(const Duration(seconds: 2));
    expect(
      engine.transfer(
          bombId: b.id,
          fromId: second,
          toId: first,
          expectedVersion: 1,
          txId: '3'),
      TransferResult.ok,
    );
  });

  test('main timer does not reset on transfer; holder loses at zero', () {
    begin(MatchType.classic);
    final b = engine.bombs.first;
    final deadline = b.deadline;
    final to = other(b);
    clock = clock.add(const Duration(seconds: 10));
    engine.transfer(
        bombId: b.id,
        fromId: b.holderId,
        toId: to,
        expectedVersion: 0,
        txId: '1');
    expect(b.deadline, deadline);
    clock = clock.add(const Duration(seconds: 21));
    engine.tick();
    expect(engine.status, MatchStatus.finished);
    expect(b.loserId, to);
    expect(
      engine.transfer(
          bombId: b.id,
          fromId: to,
          toId: 'a',
          expectedVersion: 1,
          txId: '9'),
      TransferResult.matchNotRunning,
    );
  });

  test('double bomb: two different holders, nobody holds both', () {
    begin(MatchType.double);
    expect(engine.bombs.length, 2);
    expect(engine.bombs[0].holderId, isNot(engine.bombs[1].holderId));
    final b = engine.bombs[0];
    final busy = engine.bombs[1].holderId;
    expect(
      engine.transfer(
          bombId: b.id,
          fromId: b.holderId,
          toId: busy,
          expectedVersion: 0,
          txId: '1'),
      TransferResult.ineligible,
    );
  });

  test('invisible: holding timer resets per holder, flags when expired', () {
    begin(MatchType.invisible);
    final b = engine.bombs.first;
    clock = clock.add(const Duration(seconds: 11));
    engine.tick();
    expect(b.needsTransfer, isTrue);
    engine.transfer(
        bombId: b.id,
        fromId: b.holderId,
        toId: other(b),
        expectedVersion: 0,
        txId: '1');
    expect(b.needsTransfer, isFalse);
    expect(engine.holdRemaining(b), const Duration(seconds: 10));
  });

  test('double bomb needs 3 players', () {
    final e = GameEngine();
    expect(
      e.start(
          roster: const [Player('a', 'A'), Player('b', 'B')],
          type: MatchType.double),
      isNotNull,
    );
    e.dispose();
  });
}
