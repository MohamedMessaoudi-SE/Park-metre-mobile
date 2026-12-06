import 'package:flutter/material.dart';

const Color vertTunis = Color(0xFF1F7A5C);
const Color rougeAlerte = Color(0xFFE0453C);
const Color fondSombre = Color(0xFF11161B);
const Color fondCarte = Color(0xFF1A222A);

final ThemeData themeParcmetre = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: vertTunis,
    brightness: Brightness.dark,
  ).copyWith(
    surface: fondCarte,
    error: rougeAlerte,
  ),
  scaffoldBackgroundColor: fondSombre,
  appBarTheme: const AppBarTheme(
    backgroundColor: fondCarte,
    centerTitle: false,
    elevation: 0,
  ),
  cardTheme: const CardThemeData(
    color: fondCarte,
    elevation: 0,
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(16)),
      side: BorderSide(color: Color(0xFF283541)),
    ),
  ),
  inputDecorationTheme: const InputDecorationTheme(
    filled: true,
    fillColor: Color(0xFF0E1419),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(10)),
    ),
    isDense: true,
  ),
  navigationBarTheme: const NavigationBarThemeData(
    backgroundColor: fondCarte,
    height: 68,
    labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
  ),
);
