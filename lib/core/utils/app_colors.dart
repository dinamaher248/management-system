import 'package:flutter/material.dart';

import '../design/app_tokens.dart';

/// LEGACY color names used by the old screens.
///
/// Values now point at the new design system so the old screens are
/// re-colored automatically. New code must use [AppTokens]. This file is
/// deleted in the final cleanup step, together with the old screens.
class AppColors {
  AppColors._();

  // ── Primary (was blue, now dark green) ─────────────────────
  static const primary = AppTokens.primary;
  static const primaryDark = Color(0xFF124016);
  static const primaryDeep = Color(0xFF0E3312);
  static const accent = AppTokens.secondary;
  static const darkBlue = AppTokens.primary;
  static const darkBlueLight = Color(0xFF2E7D32);
  static const lightBlue = Color(0xFF66BB6A);
  static const blue = AppTokens.primary;

  // ── Semantic Colors ────────────────────────────────────────
  static const success = AppTokens.success;
  static const warning = AppTokens.secondary;
  static const danger = AppTokens.danger;
  static const orange = AppTokens.secondary;
  static const purple = Color(0xff6A1B9A);

  // ── Backgrounds & Surfaces ─────────────────────────────────
  static const background = AppTokens.background;
  static const backgroundAlt = AppTokens.background;
  static const surface = Colors.white;
  static const card = Colors.white;
  static const inputFill = Colors.white;
  static const inputFillAlt = AppTokens.background;

  // ── Text Colors ────────────────────────────────────────────
  static const textPrimary = AppTokens.text;
  static const textSecondary = AppTokens.textSecondary;
  static const textDark = AppTokens.text;
  static const textMuted = Color(0xff9E9E9E);
  static const textSlate = AppTokens.textSecondary;

  // ── Borders & Dividers ─────────────────────────────────────
  static const divider = AppTokens.border;
  static const border = AppTokens.border;

  // ── Sidebar Navigation ─────────────────────────────────────
  static const sidebarStart = AppTokens.primary;
  static const sidebarEnd = Color(0xFF2E7D32);
  static const sidebarItem = Color(0xFF124016);

  // ── Green Accent ───────────────────────────────────────────
  static const greenAccent = Colors.greenAccent;
}
