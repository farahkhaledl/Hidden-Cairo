import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'hc_colors.dart';
import 'hc_motion.dart';
import 'hc_typography.dart';

/// Shared radii/spacing tokens.
abstract final class HcRadii {
  static const double field = 14;
  static const double card = 18;
  static const double button = 28; // pill, like the reference CTAs
  static const double sheet = 26;
}

abstract final class HcSpace {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
}

/// Hidden Cairo dark theme.
///
/// If the team already has an app-wide ThemeData, call
/// `HcTheme.applyTo(existingTheme)` instead of replacing it: it only fills in
/// the component themes this module relies on.
abstract final class HcTheme {
  static ThemeData dark() =>
      applyTo(ThemeData(useMaterial3: true, brightness: Brightness.dark));

  static ThemeData applyTo(ThemeData base) {
    const scheme = ColorScheme.dark(
      primary: HcColors.gold,
      onPrimary: HcColors.plumDeep,
      secondary: HcColors.bronze,
      onSecondary: HcColors.ivory,
      tertiary: HcColors.plumAccent,
      surface: HcColors.plum,
      onSurface: HcColors.ivory,
      onSurfaceVariant: HcColors.sand,
      surfaceContainerHighest: HcColors.plumRaised,
      error: HcColors.error,
      onError: HcColors.plumDeep,
      outline: HcColors.goldBorder,
      outlineVariant: HcColors.goldHairline,
    );

    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(HcRadii.field),
      borderSide: const BorderSide(color: HcColors.goldHairline),
    );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: HcColors.plumDeep,
      textTheme: base.textTheme.apply(
        fontFamily: HcFonts.body,
        bodyColor: HcColors.sand,
        displayColor: HcColors.ivory,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: HcColors.ivory,
        titleTextStyle: HcText.headline,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: HcColors.plumRaised.withValues(alpha: 0.72),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        labelStyle: HcText.label,
        floatingLabelStyle: HcText.label.copyWith(color: HcColors.gold),
        hintStyle: HcText.body.copyWith(color: HcColors.sandMuted),
        helperStyle: HcText.caption,
        errorStyle: HcText.caption.copyWith(color: HcColors.error),
        errorMaxLines: 3,
        prefixIconColor: HcColors.sand,
        suffixIconColor: HcColors.sand,
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: const BorderSide(color: HcColors.gold, width: 1.4),
        ),
        errorBorder: fieldBorder.copyWith(
          borderSide: const BorderSide(color: HcColors.error),
        ),
        focusedErrorBorder: fieldBorder.copyWith(
          borderSide: const BorderSide(color: HcColors.error, width: 1.4),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: HcColors.gold,
          textStyle: HcText.label.copyWith(color: HcColors.gold),
          minimumSize: const Size(48, 48), // a11y touch target
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: HcColors.goldLight,
          side: const BorderSide(color: HcColors.goldBorder),
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(HcRadii.button),
          ),
          textStyle: HcText.button.copyWith(color: HcColors.goldLight),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: HcColors.plum,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HcRadii.card),
          side: const BorderSide(color: HcColors.goldHairline),
        ),
        titleTextStyle: HcText.headline,
        contentTextStyle: HcText.body,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: HcColors.plum,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: HcColors.goldHairline,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(HcRadii.sheet),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: HcColors.plumRaised,
        contentTextStyle: HcText.bodyStrong,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HcRadii.field),
          side: const BorderSide(color: HcColors.goldHairline),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected)
                  ? HcColors.plumDeep
                  : HcColors.sand,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected)
                  ? HcColors.gold
                  : HcColors.plumRaised,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(HcColors.goldHairline),
      ),
      dividerTheme: const DividerThemeData(
        color: HcColors.goldHairline,
        thickness: 0.8,
        space: 1,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: HcColors.gold,
        linearTrackColor: HcColors.plumRaised,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: HcColors.gold,
        selectionColor: HcColors.gold.withValues(alpha: 0.3),
        selectionHandleColor: HcColors.gold,
      ),
      iconTheme: const IconThemeData(color: HcColors.gold),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: HcPageTransitionsBuilder(),
          TargetPlatform.windows: HcPageTransitionsBuilder(),
          TargetPlatform.linux: HcPageTransitionsBuilder(),
          TargetPlatform.macOS: HcPageTransitionsBuilder(),
          TargetPlatform.fuchsia: HcPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
