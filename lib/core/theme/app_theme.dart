import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const tomato = Color(0xffd63b2f);
  static const orange = Color(0xfff48b29);
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
            seedColor: tomato,
            primary: tomato,
            secondary: orange,
            surface: const Color(0xfffffbf8)),
        scaffoldBackgroundColor: const Color(0xfffffbf8),
        appBarTheme: const AppBarTheme(
            centerTitle: false,
            backgroundColor: Color(0xfffffbf8),
            foregroundColor: Color(0xff201a18)),
        cardTheme: const CardThemeData(
            elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(16))),
            color: Colors.white),
        inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none)),
      );
}
