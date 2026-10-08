import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Single source of truth for InkFlow's look. Every screen reads colors via
/// `Theme.of(context).colorScheme` or [AppColors.of], text via
/// `Theme.of(context).textTheme`, and corner radii via [AppRadius] — never
/// hardcoded hex values or font sizes. That's what makes light/dark mode
/// switching (and the next redesign) a one-file change.
///
/// Visual language (2026-10 redesign): monochrome. Off-white/near-black
/// ground, white/charcoal cards with a hairline border, black (or, in dark
/// mode, off-white) as the only accent. Color appears solely as soft status
/// tints — success, warning, danger, info.
abstract final class AppTheme {
  // Geist covers Turkish but has no ₺ (nor does the Google Fonts build).
  // Flutter fills a missing glyph from the platform font (SF on iOS,
  // Roboto on Android), so the lira sign renders — in a system face.
  static const fontFamily = 'Geist';
  static const monoFontFamily = 'GeistMono';

  static final light = _build(AppColors.light, Brightness.light);
  static final dark = _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors c, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final onAccent = isDark ? const Color(0xFF0B0B0B) : Colors.white;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.ink,
      onPrimary: onAccent,
      // Every existing `secondary` usage means "positive" (paid, approved,
      // revenue), so the slot carries the success tint.
      secondary: c.success,
      onSecondary: onAccent,
      // "Completed" status — finished, neither good nor bad news.
      tertiary: isDark ? const Color(0xFFC9C9C5) : const Color(0xFF3F3F3C),
      onTertiary: onAccent,
      error: c.danger,
      onError: onAccent,
      surface: c.background,
      onSurface: c.ink,
      onSurfaceVariant: c.muted,
      surfaceContainerLowest: c.card,
      surfaceContainerLow: c.card,
      surfaceContainer: c.card,
      surfaceContainerHigh: c.card,
      surfaceContainerHighest: c.card,
      surfaceTint: Colors.transparent,
      outline: isDark ? const Color(0xFF3A3A3A) : const Color(0xFFD4D4D0),
      outlineVariant: c.line,
      inverseSurface: c.ink,
      onInverseSurface: onAccent,
      shadow: Colors.black,
      scrim: Colors.black,
    );

    final text = _textTheme(c);
    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      side: BorderSide(color: c.line),
    );
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    );
    const controlSize = Size(64, 48);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      fontFamily: fontFamily,
      textTheme: text,
      extensions: [c],
      splashFactory: InkSparkle.splashFactory,
      dividerColor: c.line,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 16,
        titleTextStyle: text.headlineSmall,
        // Screens use transparent app bars, from which Flutter infers a
        // background and picks status-bar icons. Spell it out per theme.
        systemOverlayStyle:
            isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: c.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: cardShape,
      ),
      dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
      listTileTheme: ListTileThemeData(
        iconColor: c.muted,
        textColor: c.ink,
        titleTextStyle: text.titleSmall,
        subtitleTextStyle: text.bodySmall,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        shape: controlShape,
      ),
      iconTheme: IconThemeData(color: c.ink, size: 22),
      inputDecorationTheme: InputDecorationThemeData(
        fillColor: c.card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        labelStyle: text.bodyMedium?.copyWith(color: c.muted),
        floatingLabelStyle: text.bodyMedium?.copyWith(color: c.ink),
        hintStyle: text.bodyMedium?.copyWith(color: c.faint),
        helperStyle: text.bodySmall,
        errorStyle: text.bodySmall?.copyWith(color: c.danger),
        prefixIconColor: c.muted,
        suffixIconColor: c.muted,
        border: _inputBorder(c.line),
        enabledBorder: _inputBorder(c.line),
        disabledBorder: _inputBorder(c.line.withValues(alpha: 0.5)),
        focusedBorder: _inputBorder(c.ink, width: 1.5),
        errorBorder: _inputBorder(c.danger),
        focusedErrorBorder: _inputBorder(c.danger, width: 1.5),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.ink,
        selectionColor: c.ink.withValues(alpha: 0.18),
        selectionHandleColor: c.ink,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.ink,
          foregroundColor: onAccent,
          disabledBackgroundColor: c.tile,
          disabledForegroundColor: c.faint,
          elevation: 0,
          minimumSize: controlSize,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: controlShape,
          textStyle: text.labelLarge,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.ink,
          foregroundColor: onAccent,
          disabledBackgroundColor: c.tile,
          disabledForegroundColor: c.faint,
          minimumSize: controlSize,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: controlShape,
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.ink,
          backgroundColor: c.card,
          side: BorderSide(color: c.line),
          minimumSize: controlSize,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: controlShape,
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.ink,
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: controlShape,
          textStyle: text.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: c.ink,
          minimumSize: const Size(44, 44),
          shape: controlShape,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.ink,
        foregroundColor: onAccent,
        elevation: 2,
        focusElevation: 2,
        hoverElevation: 3,
        highlightElevation: 3,
        extendedTextStyle: text.labelLarge,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.card,
        selectedColor: c.ink,
        disabledColor: c.tile,
        checkmarkColor: onAccent,
        // Resolved per state by RawChip: ink on a resting chip, white on
        // the solid ink fill of a selected one.
        labelStyle: text.labelMedium?.copyWith(
          color: WidgetStateColor.resolveWith(
            (s) => s.contains(WidgetState.selected) ? onAccent : c.ink,
          ),
        ),
        secondaryLabelStyle: text.labelMedium?.copyWith(color: onAccent),
        side: BorderSide(color: c.line),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: c.card,
          foregroundColor: c.ink,
          selectedBackgroundColor: c.ink,
          selectedForegroundColor: onAccent,
          side: BorderSide(color: c.line),
          shape: controlShape,
          textStyle: text.labelMedium,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: onAccent,
        unselectedLabelColor: c.muted,
        labelStyle: text.labelLarge,
        unselectedLabelStyle: text.labelLarge,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        indicator: BoxDecoration(
          color: c.ink,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        splashBorderRadius: BorderRadius.circular(AppRadius.md),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: c.line),
        ),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium?.copyWith(color: c.muted),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: c.card,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.card,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        textStyle: text.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: c.line),
        ),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(c.card),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: BorderSide(color: c.line),
          )),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.ink,
        contentTextStyle: text.bodyMedium?.copyWith(color: onAccent),
        actionTextColor: onAccent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.ink,
        linearTrackColor: c.tile,
        circularTrackColor: Colors.transparent,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? onAccent : c.muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.ink : c.tile,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.ink : c.line,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.ink : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(onAccent),
        side: BorderSide(color: c.outlineStrong, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.ink : c.outlineStrong,
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: c.card,
        indicatorColor: c.ink,
        selectedIconTheme: IconThemeData(color: onAccent),
        unselectedIconTheme: IconThemeData(color: c.muted),
        selectedLabelTextStyle: text.labelMedium?.copyWith(color: c.ink),
        unselectedLabelTextStyle: text.labelMedium?.copyWith(color: c.muted),
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: c.card,
        headerForegroundColor: c.ink,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        todayBorder: BorderSide(color: c.ink),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: c.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  /// Type scale. Tight negative tracking on the large sizes is what gives the
  /// grotesk its editorial feel; body sizes stay neutral for readability.
  static TextTheme _textTheme(AppColors c) {
    TextStyle s(double size, FontWeight weight, {double tracking = 0, double? height, Color? color}) {
      return TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: weight,
        letterSpacing: tracking,
        height: height,
        color: color ?? c.ink,
      );
    }

    return TextTheme(
      displayLarge: s(48, FontWeight.w600, tracking: -1.8, height: 1.05),
      displayMedium: s(40, FontWeight.w600, tracking: -1.5, height: 1.05),
      displaySmall: s(32, FontWeight.w600, tracking: -1.1, height: 1.1),
      headlineLarge: s(28, FontWeight.w600, tracking: -0.9, height: 1.15),
      headlineMedium: s(26, FontWeight.w600, tracking: -0.8, height: 1.15),
      headlineSmall: s(22, FontWeight.w600, tracking: -0.6, height: 1.2),
      titleLarge: s(18, FontWeight.w600, tracking: -0.3, height: 1.25),
      titleMedium: s(16, FontWeight.w600, tracking: -0.2, height: 1.3),
      titleSmall: s(14.5, FontWeight.w600, tracking: -0.1, height: 1.3),
      bodyLarge: s(16, FontWeight.w400, height: 1.45),
      bodyMedium: s(14, FontWeight.w400, height: 1.45),
      bodySmall: s(12.5, FontWeight.w400, height: 1.4, color: c.muted),
      labelLarge: s(14, FontWeight.w500, height: 1.2),
      labelMedium: s(12, FontWeight.w500, height: 1.2),
      labelSmall: s(11, FontWeight.w500, tracking: 0.2, height: 1.2),
    );
  }

  /// Small uppercase mono caption above a group ("// BUGÜN"). The one place
  /// the mono face appears — a quiet nod to the studio's craft-tool feel.
  static TextStyle sectionLabel(BuildContext context) {
    return TextStyle(
      fontFamily: monoFontFamily,
      fontSize: 11,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.6,
      color: AppColors.of(context).muted,
    );
  }
}

/// Corner radii. Three steps cover everything; [pill] is for status chips.
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double pill = 999;
}

/// Colors the Material [ColorScheme] has no slot for: the card hairline, the
/// subtle tile fill behind icons/time badges, the muted/faint text greys and
/// the status tints.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color background;
  final Color card;
  final Color tile;
  final Color line;
  final Color outlineStrong;
  final Color ink;
  final Color muted;
  final Color faint;
  final Color success;
  final Color warning;
  final Color danger;
  final Color info;

  const AppColors({
    required this.background,
    required this.card,
    required this.tile,
    required this.line,
    required this.outlineStrong,
    required this.ink,
    required this.muted,
    required this.faint,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
  });

  static const light = AppColors(
    background: Color(0xFFF4F4F2),
    card: Color(0xFFFFFFFF),
    tile: Color(0xFFF0F0EE),
    line: Color(0xFFE7E7E4),
    outlineStrong: Color(0xFFA3A39F),
    ink: Color(0xFF111111),
    muted: Color(0xFF6B6B68),
    faint: Color(0xFFA3A39F),
    success: Color(0xFF2B7349),
    warning: Color(0xFFA15C00),
    danger: Color(0xFFC0362C),
    info: Color(0xFF6B4FA0),
  );

  static const dark = AppColors(
    background: Color(0xFF0B0B0B),
    card: Color(0xFF161616),
    tile: Color(0xFF222222),
    line: Color(0xFF262626),
    outlineStrong: Color(0xFF5C5C59),
    ink: Color(0xFFF2F2F0),
    muted: Color(0xFF9A9A96),
    faint: Color(0xFF5C5C59),
    success: Color(0xFF7FCB98),
    warning: Color(0xFFF2B562),
    danger: Color(0xFFF08A80),
    info: Color(0xFFB9A2E0),
  );

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ?? light;

  /// Soft fill behind a status label drawn in [color].
  Color tint(Color color) => color.withValues(alpha: card == light.card ? 0.10 : 0.16);

  /// Appointment status → label color. `completed` stays neutral: finished
  /// is neither good nor bad news.
  Color appointmentStatus(String status) => switch (status) {
        'confirmed' => success,
        'cancelled' => danger,
        'completed' => ink,
        'no_show' => info,
        _ => warning,
      };

  @override
  AppColors copyWith({
    Color? background,
    Color? card,
    Color? tile,
    Color? line,
    Color? outlineStrong,
    Color? ink,
    Color? muted,
    Color? faint,
    Color? success,
    Color? warning,
    Color? danger,
    Color? info,
  }) {
    return AppColors(
      background: background ?? this.background,
      card: card ?? this.card,
      tile: tile ?? this.tile,
      line: line ?? this.line,
      outlineStrong: outlineStrong ?? this.outlineStrong,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      faint: faint ?? this.faint,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      info: info ?? this.info,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      card: Color.lerp(card, other.card, t)!,
      tile: Color.lerp(tile, other.tile, t)!,
      line: Color.lerp(line, other.line, t)!,
      outlineStrong: Color.lerp(outlineStrong, other.outlineStrong, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      faint: Color.lerp(faint, other.faint, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      info: Color.lerp(info, other.info, t)!,
    );
  }
}

/// Opacity steps used throughout the app for secondary/tertiary text and
/// borders, expressed relative to [ColorScheme.onSurface] so they invert
/// correctly between dark and light mode.
extension OnSurfaceOpacity on ColorScheme {
  Color onSurfaceAt(double opacity) => onSurface.withValues(alpha: opacity);
}
