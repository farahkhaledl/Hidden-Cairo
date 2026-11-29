import 'package:flutter/material.dart';

/// Hidden Cairo palette, sampled from the team's visual reference:
/// dark plum/charcoal surfaces, antique gold + bronze accents, ivory text.
///
/// If the team already has a shared palette, map these names onto it in one
/// place (this file) instead of editing individual screens.
abstract final class HcColors {
  // Surfaces (darkest → lightest)
  static const Color night = Color(0xFF16101A); // deepest backdrop / sky top
  static const Color plumDeep = Color(0xFF1F1622); // scaffold background
  static const Color plum = Color(0xFF2A1E2E); // cards, sheets
  static const Color plumRaised = Color(0xFF35273A); // fields, raised cards
  static const Color plumAccent = Color(0xFF5A3B5E); // emblem interior, chips

  // Metals
  static const Color goldLight = Color(0xFFE6C08A);
  static const Color gold = Color(0xFFD3A363);
  static const Color bronze = Color(0xFFAF7A40);
  static const Color bronzeDeep = Color(0xFF7C5228);

  // Text
  static const Color ivory = Color(0xFFF3E7D3);
  static const Color sand = Color(0xFFC9B79B); // secondary text
  static const Color sandMuted = Color(0xFF8F8070); // hints, disabled

  // Feedback (muted to stay inside the palette; never the only signal)
  static const Color error = Color(0xFFE58C7A);
  static const Color success = Color(0xFF9CC6A4);
  static const Color warning = Color(0xFFE3B466);

  // Lines
  static const Color goldHairline = Color(0x47D3A363); // gold @ 28%
  static const Color goldBorder = Color(0x8CD3A363); // gold @ 55%

  static const LinearGradient goldButton = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [goldLight, gold, bronze],
    stops: [0.0, 0.45, 1.0],
  );

  static const LinearGradient skyGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [night, Color(0xFF2B1D2C), Color(0xFF4A2F33), Color(0xFF6B4532)],
    stops: [0.0, 0.45, 0.78, 1.0],
  );
}
