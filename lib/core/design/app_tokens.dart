import 'package:flutter/material.dart';

/// Single source of truth for the Al-Ruya design system.
/// Colors, spacing and radius come from the client's design brief.
class AppTokens {
  AppTokens._();

  // ── Colors ────────────────────────────────────────────────
  static const primary = Color(0xFF1B5E20); // dark green: buttons, headings
  static const secondary = Color(0xFFF57C00); // orange: alerts, dues
  static const background = Color(0xFFF7F8F5);
  static const card = Colors.white;
  static const text = Color(0xFF212121);
  static const textSecondary = Color(0xFF757575);
  static const success = Color(0xFF2E7D32); // income / collection
  static const danger = Color(0xFFC62828); // outgoing / debt
  static const border = Color(0xFFE3E6DF);

  // ── Spacing (8 / 16 / 24) ─────────────────────────────────
  static const double s1 = 8;
  static const double s2 = 16;
  static const double s3 = 24;

  // ── Radius ────────────────────────────────────────────────
  static const double radius = 12;
  static BorderRadius get borderRadius => BorderRadius.circular(radius);

  // ── Font ──────────────────────────────────────────────────
  static const fontFamily = 'Cairo';
}

/// Text styles: title 22 bold, subtitle 16, body 14, money 18 bold.
class AppType {
  AppType._();

  static TextStyle _s(double size, FontWeight w, Color c) => TextStyle(
        fontFamily: AppTokens.fontFamily,
        fontSize: size,
        fontWeight: w,
        color: c,
        // Cairo is a variable font; set the weight axis explicitly.
        fontVariations: [FontVariation('wght', w.value.toDouble())],
      );

  static final title = _s(22, FontWeight.w700, AppTokens.primary);
  static final subtitle = _s(16, FontWeight.w600, AppTokens.text);
  static final body = _s(14, FontWeight.w400, AppTokens.text);
  static final bodyBold = _s(14, FontWeight.w700, AppTokens.text);
  static final secondary = _s(14, FontWeight.w400, AppTokens.textSecondary);
  static final money = _s(18, FontWeight.w700, AppTokens.text);
}
