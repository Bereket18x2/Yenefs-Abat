import 'package:flutter/material.dart';

import 'app_colors.dart';

/// The app-wide Material theme, built from the same [AppColors] palette the
/// screens use directly, so framework widgets (dialogs, snack bars, switches,
/// pickers, text fields) match the hand-built manuscript surfaces in both
/// light and dark mode. Both modes use the bundled Noto Sans Ethiopic so
/// Ge'ez script renders the same everywhere.
class AppTheme {
  AppTheme._();

  static const String fontFamily = 'NotoSansEthiopic';

  static ThemeData build({required bool dark}) {
    final c = AppColors(dark);
    final scheme = ColorScheme(
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: c.primary,
      onPrimary: c.onPrimary,
      secondary: c.gold,
      onSecondary: c.onGold,
      tertiary: c.teal,
      onTertiary: c.onPrimary,
      error: c.red,
      onError: c.onPrimary,
      surface: c.card,
      onSurface: c.text,
      onSurfaceVariant: c.muted,
      outline: c.border,
      outlineVariant: c.border.withAlpha(120),
      surfaceContainerHighest: c.strip,
      surfaceContainerHigh: c.goldBg,
      surfaceContainer: c.card,
      surfaceContainerLow: c.card,
      surfaceContainerLowest: c.bg,
      inverseSurface: c.text,
      onInverseSurface: c.bg,
      inversePrimary: c.gold,
      shadow: Colors.black,
      scrim: Colors.black,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      brightness: scheme.brightness,
    );
    final text = base.textTheme.apply(bodyColor: c.text, displayColor: c.text, fontFamily: fontFamily);
    final radius12 = BorderRadius.circular(12);

    return base.copyWith(
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      dividerColor: c.border,
      splashFactory: InkSparkle.splashFactory,
      textTheme: text.copyWith(
        headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800, height: 1.25),
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w800, height: 1.3),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        bodyLarge: text.bodyLarge?.copyWith(height: 1.55),
        bodyMedium: text.bodyMedium?.copyWith(height: 1.5),
      ),
      iconTheme: IconThemeData(color: c.gold),
      appBarTheme: AppBarTheme(
        backgroundColor: c.hero,
        foregroundColor: c.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontFamily: fontFamily, fontSize: 17, fontWeight: FontWeight.w800, color: c.text),
        iconTheme: IconThemeData(color: c.gold),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: c.gold.withAlpha(110))),
        titleTextStyle: TextStyle(fontFamily: fontFamily, fontSize: 18, fontWeight: FontWeight.w800, color: c.text),
        contentTextStyle: TextStyle(fontFamily: fontFamily, fontSize: 14, height: 1.55, color: c.muted),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: c.border,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.text,
        contentTextStyle: TextStyle(fontFamily: fontFamily, color: c.bg, fontSize: 13.5),
        actionTextColor: c.gold,
        shape: RoundedRectangleBorder(borderRadius: radius12),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.goldText,
          textStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w700),
          minimumSize: const Size(48, 44),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          minimumSize: const Size(64, 50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontFamily: fontFamily, fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 0.4),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.goldText,
          side: BorderSide(color: c.gold.withAlpha(160)),
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.card,
        hintStyle: TextStyle(color: c.muted, fontSize: 13.5),
        labelStyle: TextStyle(color: c.muted),
        floatingLabelStyle: TextStyle(color: c.goldText),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: radius12, borderSide: BorderSide(color: c.border)),
        enabledBorder: OutlineInputBorder(borderRadius: radius12, borderSide: BorderSide(color: c.border)),
        focusedBorder: OutlineInputBorder(borderRadius: radius12, borderSide: BorderSide(color: c.gold, width: 1.6)),
        errorBorder: OutlineInputBorder(borderRadius: radius12, borderSide: BorderSide(color: c.red)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.onGold : c.muted),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.gold : c.strip),
        trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.gold : c.border),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.gold : Colors.transparent),
        checkColor: WidgetStatePropertyAll(c.onGold),
        side: BorderSide(color: c.muted, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: c.gold,
        inactiveTrackColor: c.border,
        thumbColor: c.gold,
        overlayColor: c.gold.withAlpha(40),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.gold, linearTrackColor: c.border, circularTrackColor: c.border),
      tabBarTheme: TabBarThemeData(
        labelColor: c.goldText,
        unselectedLabelColor: c.muted,
        indicatorColor: c.gold,
        dividerColor: Colors.transparent,
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: c.card,
        hourMinuteColor: c.goldBg,
        hourMinuteTextColor: c.text,
        dayPeriodColor: c.goldBg,
        dayPeriodTextColor: c.goldText,
        dialBackgroundColor: c.strip,
        dialHandColor: c.gold,
        dialTextColor: c.text,
        entryModeIconColor: c.gold,
        confirmButtonStyle: ButtonStyle(foregroundColor: WidgetStatePropertyAll(c.goldText)),
        cancelButtonStyle: ButtonStyle(foregroundColor: WidgetStatePropertyAll(c.muted)),
      ),
      listTileTheme: ListTileThemeData(iconColor: c.gold, textColor: c.text),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
      }),
    );
  }
}
