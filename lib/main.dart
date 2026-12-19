import 'package:flutter/material.dart';

import 'theme.dart';
import 'ui/home_screen.dart';

void main() => runApp(const HotPotatoApp());

class HotPotatoApp extends StatelessWidget {
  const HotPotatoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HOT POTATO',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const HomeScreen(),
    );
  }
}
