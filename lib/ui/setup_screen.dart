import 'package:flutter/material.dart';

import '../engine/game_engine.dart';
import '../engine/models.dart';
import '../theme.dart';
import 'game_screen.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  double _players = 3;
  double _seconds = 40;
  MatchType _type = MatchType.classic;

  void _start() {
    final engine = GameEngine();
    final roster = [
      for (var i = 1; i <= _players.round(); i++) Player('p$i', 'Player $i'),
    ];
    final err = engine.start(
      roster: roster,
      type: _type,
      minSeconds: _seconds.round(),
      maxSeconds: _seconds.round() + 15,
    );
    if (err != null) {
      engine.dispose();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => GameScreen(engine: engine)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Match setup')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final t in MatchType.values)
            Card(
              color: kCard,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                    color: _type == t ? kRed : Colors.transparent, width: 2),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                title: Text(t.title,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold)),
                subtitle: Text(t.summary),
                trailing: _type == t
                    ? const Icon(Icons.check_circle, color: kRed)
                    : null,
                onTap: () => setState(() => _type = t),
              ),
            ),
          const SizedBox(height: 16),
          Text('Players: ${_players.round()}'),
          Slider(
            value: _players,
            min: 2,
            max: 6,
            divisions: 4,
            onChanged: (v) => setState(() => _players = v),
          ),
          Text('Main timer: about ${_seconds.round()}-${_seconds.round() + 15} s'),
          Slider(
            value: _seconds,
            min: 20,
            max: 120,
            divisions: 20,
            onChanged: (v) => setState(() => _seconds = v),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _start, child: const Text('Start match')),
        ],
      ),
    );
  }
}
