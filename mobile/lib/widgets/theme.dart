import 'package:flutter/material.dart';
import '../l10n/language.dart';

const ink = Color(0xff173e3a),
    pine = Color(0xff075b50),
    mint = Color(0xffdef0e9),
    paper = Color(0xfffaf7f0),
    line = Color(0xffe7e2d7),
    muted = Color(0xff526761),
    apricot = Color(0xffffd6ac),
    rust = Color(0xff934021);

ThemeData bookTheme([TeluguFont font = TeluguFont.hind]) {
  final scheme = ColorScheme.fromSeed(
    seedColor: pine,
    primary: pine,
    surface: Colors.white,
    secondaryContainer: mint,
    onSecondaryContainer: ink,
    onSurface: ink,
  );
  return ThemeData(
    fontFamilyFallback: font.fallback,
    colorScheme: scheme,
    scaffoldBackgroundColor: paper,
    appBarTheme: AppBarTheme(
      backgroundColor: paper,
      foregroundColor: ink,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.w700,
        color: ink,
        fontFamilyFallback: font.fallback,
      ),
    ),
    dividerColor: line,
    dividerTheme: const DividerThemeData(space: 1, color: line),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 56),
        textStyle: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 17,
          letterSpacing: 0,
          fontFamilyFallback: font.fallback,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      hintStyle: const TextStyle(color: muted),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: line),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: pine),
      ),
    ),
  );
}
