import 'package:flutter/material.dart';

class AppTheme {
  static final _baseLightScheme = ColorScheme.fromSeed(
    seedColor: Colors.green,
    brightness: Brightness.light,
  );
  static final _baseDarkScheme = ColorScheme.fromSeed(
    seedColor: Colors.green,
    brightness: Brightness.dark,
  );

  static ThemeData get light => ThemeData(
    colorScheme: _baseLightScheme,
    useMaterial3: true,
    appBarTheme: const AppBarTheme(centerTitle: true),
    visualDensity: VisualDensity.adaptivePlatformDensity,
  );

  static ThemeData get dark => ThemeData(
    colorScheme: _baseDarkScheme,
    useMaterial3: true,
    appBarTheme: const AppBarTheme(centerTitle: true),
    visualDensity: VisualDensity.adaptivePlatformDensity,
  );
}
