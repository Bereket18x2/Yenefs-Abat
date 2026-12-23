import 'package:flutter/material.dart';

// ═══════════════════════════════════════════════
// THEME
// ═══════════════════════════════════════════════

// ብራና (illuminated-manuscript) palette: light mode is aged parchment with
// ink-brown text, antique-gold rules and deep-burgundy accents; dark mode is
// the same manuscript by candlelight — a burgundy-black ground rather than
// pure black. Burgundy (the `terracotta` pigment slot, kept under that name
// for compatibility) and teal are the two pigment accents that, together
// with gold, make up the traditional three-colour interlace borders seen in
// Ge'ez manuscripts and icons.
//
// Contrast (WCAG 2.1, against `card`): text ≥ 14:1, muted ≥ 6.7:1,
// label ≥ 4.7:1, goldText ≥ 5.6:1, onPrimary on primary ≥ 8:1,
// onGold on gold ≥ 4.6:1. `gold` itself is for icons, rules and large
// display text (≥ 3:1); use `goldText` for gold-coloured body text.
class AppColors {
  final bool dark;
  const AppColors(this.dark);

  // Surfaces
  Color get bg => dark ? const Color(0xFF150D0B) : const Color(0xFFF3E9D2);
  Color get card => dark ? const Color(0xFF221613) : const Color(0xFFFBF6EA);
  Color get hero => dark ? const Color(0xFF1D120F) : const Color(0xFFEFE3C7);
  Color get strip => dark ? const Color(0xFF2E1F1A) : const Color(0xFFECDDBC);
  Color get goldBg => dark ? const Color(0xFF33231A) : const Color(0xFFF5E8C6);
  Color get border => dark ? const Color(0xFF4E3729) : const Color(0xFFD8C08E);

  // Ink
  Color get text => dark ? const Color(0xFFF2E6CC) : const Color(0xFF2A1A10);
  Color get muted => dark ? const Color(0xFFC3A984) : const Color(0xFF6B5238);
  Color get label => dark ? const Color(0xFFA58B66) : const Color(0xFF86684A);

  // Gold
  Color get gold => dark ? const Color(0xFFD9AE55) : const Color(0xFFA6772A);
  Color get goldText => dark ? const Color(0xFFE2BC6A) : const Color(0xFF855A14);
  /// Ink for text/icons placed on a gold fill.
  Color get onGold => const Color(0xFF1E120A);

  // Pigments
  Color get burgundy => dark ? const Color(0xFFC9636C) : const Color(0xFF7B1E2C);
  Color get terracotta => dark ? const Color(0xFFC9636C) : const Color(0xFF9E2B30);
  Color get teal => dark ? const Color(0xFF5BAE97) : const Color(0xFF2F6E62);

  /// Primary call-to-action fill: burgundy on parchment, gold by night.
  Color get primary => dark ? gold : const Color(0xFF7B1E2C);
  Color get onPrimary => dark ? onGold : const Color(0xFFFFF4DC);

  // Success/error states use the same two pigments so nothing on screen
  // falls outside the manuscript palette.
  Color get green => teal;
  Color get red => terracotta;
}
