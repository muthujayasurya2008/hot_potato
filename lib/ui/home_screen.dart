import 'package:flutter/material.dart';

import '../theme.dart';
import 'setup_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.local_fire_department, size: 96, color: kRed),
              const SizedBox(height: 12),
              const Text(
                'HOT POTATO',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: 2),
              ),
              const SizedBox(height: 8),
              const Text(
                'Pass the bomb before it blows.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.white70),
              ),
              const SizedBox(height: 48),
              FilledButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SetupScreen()),
                ),
                child: const Text('Practice mode (one phone)'),
              ),
              const SizedBox(height: 12),
              const FilledButton(
                onPressed: null,
                child: Text('Bluetooth match (coming in phase 2)'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
