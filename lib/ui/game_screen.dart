import 'package:flutter/material.dart';

import '../engine/game_engine.dart';
import '../engine/models.dart';
import '../theme.dart';

/// Practice mode: one phone stands in for every player. Pick whose phone you
/// are "viewing as"; the "Bump" buttons stand in for the future BLE handshake.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.engine});
  final GameEngine engine;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late String _viewAs = widget.engine.players.first.id;

  @override
  void dispose() {
    widget.engine.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    final s = (d.inMilliseconds / 1000).ceil();
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  void _bump(Bomb b, String toId) {
    final r = widget.engine.transfer(
      bombId: b.id,
      fromId: _viewAs,
      toId: toId,
      expectedVersion: b.version,
      txId: '${DateTime.now().microsecondsSinceEpoch}',
    );
    if (r != TransferResult.ok) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Transfer rejected: ${r.name}')));
    }
    // Invisible mode: deliberately no sound, vibration or banner on success.
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.engine,
      builder: (context, _) {
        final e = widget.engine;
        if (e.status == MatchStatus.finished) return _results(e);
        return Scaffold(
          appBar: AppBar(title: Text(e.matchType.title)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('Viewing as (stand-in for each player\'s phone):'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final p in e.players)
                    ChoiceChip(
                      label: Text(p.name),
                      selected: _viewAs == p.id,
                      onSelected: (_) => setState(() => _viewAs = p.id),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              for (final b in e.bombs) _bombCard(e, b),
            ],
          ),
        );
      },
    );
  }

  Widget _bombCard(GameEngine e, Bomb b) {
    final label = e.bombs.length > 1 ? 'Bomb ${b.id.substring(1)}' : 'Bomb';
    final mine = !b.exploded && b.holderId == _viewAs;
    final hold = e.holdRemaining(b);

    return Card(
      color: mine ? const Color(0xFF4A1414) : kCard,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(label, textAlign: TextAlign.center),
            Text(
              b.exploded ? 'BOOM' : _fmt(e.remaining(b)),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 64, fontWeight: FontWeight.w900, color: kRed),
            ),
            if (b.exploded)
              Text('${e.playerById(b.loserId!).name} was holding it',
                  textAlign: TextAlign.center),
            if (mine) ...[
              const SizedBox(height: 8),
              const Text('YOU HAVE THE BOMB',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              if (hold != null)
                Text(
                  b.needsTransfer
                      ? 'Holding limit hit - find someone nearby!'
                      : 'Holding limit: ${_fmt(hold)}',
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: 12),
              for (final p in e.eligibleRecipients(b))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FilledButton(
                    onPressed: () => _bump(b, p.id),
                    child: Text('Bump ${p.name}'),
                  ),
                ),
            ] else if (!b.exploded)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('You are safe... for now.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _results(GameEngine e) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.whatshot, size: 96, color: kRed),
              const Text('BOOM!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 48, fontWeight: FontWeight.w900)),
              const SizedBox(height: 16),
              for (final b in e.bombs)
                Text('${e.playerById(b.loserId!).name} loses',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 24)),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: () => Navigator.of(context)
                    .popUntil((route) => route.isFirst),
                child: const Text('Back to home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
