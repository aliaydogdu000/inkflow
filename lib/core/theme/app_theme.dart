import 'package:flutter/material.dart';

/// Single source of truth for InkFlow's palette. Every screen should read
/// colors via `Theme.of(context).colorScheme` (or the [surfaceContainer]
/// extension below for card/dialog backgrounds) instead of hardcoding hex
/// values — that's what makes light/dark mode switching actually work.
abstract final class AppTheme {
  static const _primary = Color(0xFFBB86FC);
  static const _secondary = Color(0xFF03DAC6);
  static const _error = Color(0xFFCF6679);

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
    fontFamily: 'Roboto',
  );

  static final light = ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: const Color(0xFFF6F5FA),
    colorScheme: const ColorScheme.light(
      primary: _primary,
      onPrimary: Colors.black,
      secondary: _secondary,
      onSecondary: Colors.black,
      surface: Color(0xFFF6F5FA),
      onSurface: Color(0xFF1B1B1F),
      surfaceContainerHighest: Colors.white,
      error: _error,
      onError: Colors.black,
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
