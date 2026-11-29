import 'package:flutter/material.dart';

import 'hc_colors.dart';

/// Font families bundled in `assets/fonts` (SIL Open Font License).
/// Bundled rather than fetched at runtime: works offline, no third-party
/// network call on the auth screens.
abstract final class HcFonts {
  /// Display serif for titles ("Hidden Cairo", "My Profile").
  static const String display = 'CormorantGaramond';

  /// Engraved capitals for eyebrows/labels ("HISTORICAL QUESTION").
  static const String engraved = 'Cinzel';

  /// Clean sans for forms, body and errors.
  static const String body = 'Manrope';
}

List<FontVariation> _w(double weight) => [FontVariation.weight(weight)];

abstract final class HcText {
  static final TextStyle brand = TextStyle(
    fontFamily: HcFonts.display,
    fontVariations: _w(600),
    fontWeight: FontWeight.w600,
    fontSize: 46,
    height: 1.0,
    color: HcColors.goldLight,
    letterSpacing: 0.5,
  );

  static final TextStyle title = TextStyle(
    fontFamily: HcFonts.display,
    fontVariations: _w(600),
    fontWeight: FontWeight.w600,
    fontSize: 30,
    height: 1.15,
    color: HcColors.ivory,
  );

  static final TextStyle headline = TextStyle(
    fontFamily: HcFonts.display,
    fontVariations: _w(600),
    fontWeight: FontWeight.w600,
    fontSize: 22,
    height: 1.2,
    color: HcColors.ivory,
  );

  static final TextStyle eyebrow = TextStyle(
    fontFamily: HcFonts.engraved,
    fontVariations: _w(600),
    fontWeight: FontWeight.w600,
    fontSize: 11.5,
    letterSpacing: 1.8,
    color: HcColors.gold,
  );

  static final TextStyle body = TextStyle(
    fontFamily: HcFonts.body,
    fontVariations: _w(450),
    fontSize: 15,
    height: 1.45,
    color: HcColors.sand,
  );

  static final TextStyle bodyStrong = TextStyle(
    fontFamily: HcFonts.body,
    fontVariations: _w(650),
    fontWeight: FontWeight.w600,
    fontSize: 15,
    height: 1.4,
    color: HcColors.ivory,
  );

  static final TextStyle label = TextStyle(
    fontFamily: HcFonts.body,
    fontVariations: _w(600),
    fontWeight: FontWeight.w600,
    fontSize: 13,
    letterSpacing: 0.2,
    color: HcColors.sand,
  );

  static final TextStyle caption = TextStyle(
    fontFamily: HcFonts.body,
    fontVariations: _w(500),
    fontSize: 12.5,
    height: 1.35,
    color: HcColors.sandMuted,
  );

  static final TextStyle button = TextStyle(
    fontFamily: HcFonts.body,
    fontVariations: _w(700),
    fontWeight: FontWeight.w700,
    fontSize: 16,
    letterSpacing: 0.3,
    color: HcColors.plumDeep,
  );
}
