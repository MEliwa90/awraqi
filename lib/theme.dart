import 'package:flutter/material.dart';

/// ألوان الهوية: كحلي رسمي + كريمي دافي + لمسة ذهبية واحدة.
class C {
  static const Color navy = Color(0xFF0F1E33);
  static const Color navyLight = Color(0xFF1E3552);
  static const Color cream = Color(0xFFF7F1E3);
  static const Color card = Color(0xFFFFFCF5);
  static const Color gold = Color(0xFFB98A3E);
  static const Color ink = Color(0xFF12202F);
  static const Color inkSoft = Color(0xFF63707F);
  static const Color line = Color(0xFFE4DCC9);
  static const Color green = Color(0xFF2F7D5B);
  static const Color orange = Color(0xFFC2762A);
  static const Color red = Color(0xFFB03A2E);
  static const Color greenBg = Color(0xFFE7F1EA);
  static const Color orangeBg = Color(0xFFFBEDDD);
  static const Color redBg = Color(0xFFF8E3E0);
}

/// مقاسات الخط. كبيرة عمداً: التطبيق لازم يتقري على موبايل أب أو أم.
class T {
  static const TextStyle h1 = TextStyle(fontFamily: 'PlexArabic', fontSize: 32, fontWeight: FontWeight.w700, color: C.cream, height: 1.25);
  static const TextStyle h2 = TextStyle(fontFamily: 'PlexArabic', fontSize: 23, fontWeight: FontWeight.w700, color: C.ink, height: 1.35);
  static const TextStyle h3 = TextStyle(fontFamily: 'PlexArabic', fontSize: 19, fontWeight: FontWeight.w600, color: C.ink, height: 1.35);
  static const TextStyle body = TextStyle(fontFamily: 'PlexArabic', fontSize: 17, fontWeight: FontWeight.w400, color: C.ink, height: 1.55);
  static const TextStyle small = TextStyle(fontFamily: 'PlexArabic', fontSize: 15, fontWeight: FontWeight.w400, color: C.inkSoft, height: 1.45);
  static const TextStyle label = TextStyle(fontFamily: 'PlexArabic', fontSize: 16, fontWeight: FontWeight.w600, color: C.ink, height: 1.3);
  static const TextStyle btn = TextStyle(fontFamily: 'PlexArabic', fontSize: 18, fontWeight: FontWeight.w600, height: 1.2);
}

ThemeData buildTheme() {
  const ColorScheme scheme = ColorScheme.light(
    primary: C.navy,
    onPrimary: C.cream,
    secondary: C.gold,
    onSecondary: C.navy,
    surface: C.card,
    onSurface: C.ink,
    error: C.red,
    onError: Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: C.cream,
    fontFamily: 'PlexArabic',
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: const AppBarTheme(
      backgroundColor: C.navy,
      foregroundColor: C.cream,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(fontFamily: 'PlexArabic', fontSize: 20, fontWeight: FontWeight.w600, color: C.cream),
      iconTheme: IconThemeData(color: C.cream),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: C.navy,
        foregroundColor: C.cream,
        minimumSize: const Size.fromHeight(58),
        textStyle: T.btn,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: C.navy,
        minimumSize: const Size.fromHeight(56),
        textStyle: T.btn,
        side: const BorderSide(color: C.navy, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: C.navy, textStyle: const TextStyle(fontFamily: 'PlexArabic', fontSize: 17, fontWeight: FontWeight.w600)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      hintStyle: const TextStyle(fontFamily: 'PlexArabic', fontSize: 16, color: C.inkSoft),
      labelStyle: const TextStyle(fontFamily: 'PlexArabic', fontSize: 16, color: C.inkSoft),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.gold, width: 1.8)),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: C.navy,
      contentTextStyle: TextStyle(fontFamily: 'PlexArabic', fontSize: 16, color: C.cream),
      behavior: SnackBarBehavior.floating,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: C.card,
      titleTextStyle: T.h3,
      contentTextStyle: T.body,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(20))),
    ),
  );
}
