import 'package:flutter/material.dart';

const kBg = Color(0xFF1A1A1D);
const kCard = Color(0xFF26262B);
const kRed = Color(0xFFE53935);

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: kBg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: kRed,
      brightness: Brightness.dark,
    ).copyWith(primary: kRed),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    ),
  );
}
