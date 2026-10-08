import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Single source of truth for InkFlow's palette. Every screen should read
/// colors via `Theme.of(context).colorScheme` (or the [surfaceContainer]
/// extension below for card/dialog backgrounds) instead of hardcoding hex
/// values — that's what makes light/dark mode switching actually work.
abstract final class AppTheme {
  static const _primary = Color(0xFFBB86FC);
  static const _secondary = Color(0xFF03DAC6);
  static const _error = Color(0xFFCF6679);

  // Light-mode variants. The dark-mode accents are pastel by design and fall
  // to ~2:1 on the light background (primary 2.4, secondary 1.6), so text
  // and outlines drawn in them were unreadable. These keep the hues and
  // clear 4:1+ on the light background and under white labels.
  static const _primaryLight = Color(0xFF7C3AED);
  static const _secondaryLight = Color(0xFF018786);
  static const _errorLight = Color(0xFFB00020);

  static final dark = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: const Color(0xFF0D0D0D),
    colorScheme: const ColorScheme.dark(
      primary: _primary,
      onPrimary: Colors.black,
      secondary: _secondary,
      onSecondary: Colors.black,
      surface: Color(0xFF0D0D0D),
      onSurface: Colors.white,
      surfaceContainerHighest: Color(0xFF1E1E1E),
      error: _error,
      onError: Colors.black,
    ),
    // Screens use transparent app bars, from which Flutter infers a dark
    // background and picks light status-bar icons. Spell it out per theme.
    appBarTheme: const AppBarTheme(
      systemOverlayStyle: SystemUiOverlayStyle.light,
    ),
    fontFamily: 'Roboto',
  );

  static final light = ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: const Color(0xFFF6F5FA),
    colorScheme: const ColorScheme.light(
      primary: _primaryLight,
      onPrimary: Colors.white,
      secondary: _secondaryLight,
      onSecondary: Colors.white,
      surface: Color(0xFFF6F5FA),
      onSurface: Color(0xFF1B1B1F),
      surfaceContainerHighest: Colors.white,
      error: _errorLight,
      onError: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      systemOverlayStyle: SystemUiOverlayStyle.dark,
    ),
    fontFamily: 'Roboto',
  );
}

/// Opacity steps used throughout the app for secondary/tertiary text and
/// borders, expressed relative to [ColorScheme.onSurface] so they invert
/// correctly between dark and light mode.
extension OnSurfaceOpacity on ColorScheme {
  Color onSurfaceAt(double opacity) => onSurface.withValues(alpha: opacity);
}
