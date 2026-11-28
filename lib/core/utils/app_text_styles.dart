import 'package:flutter/material.dart';

import 'app_colors.dart';

/// جميع الـ TextStyles المستخدمة في التطبيق مجمّعة في مكان واحد
class AppTextStyles {
  AppTextStyles._();

  // ── Headings ───────────────────────────────────────────────
  static const h1 = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
  );

  static const h2 = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.bold,
    color: AppColors.textDark,
  );

  static const h3 = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.textDark,
  );

  static const h4 = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.bold,
    color: AppColors.textDark,
  );

  // ── Body ───────────────────────────────────────────────────
  static const body = TextStyle(fontSize: 14, color: AppColors.textPrimary);

  static const bodySecondary = TextStyle(
    fontSize: 13,
    color: AppColors.textSecondary,
  );

  static const bodySmall = TextStyle(
    fontSize: 12,
    color: AppColors.textSecondary,
  );

  static const caption = TextStyle(fontSize: 11, color: AppColors.textMuted);

  // ── Labels ─────────────────────────────────────────────────
  static const fieldLabel = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: AppColors.textSecondary,
  );

  // ── AppBar ─────────────────────────────────────────────────
  static const appBarTitle = TextStyle(
    color: Colors.white,
    fontWeight: FontWeight.w700,
    fontSize: 18,
  );

  // ── Navigation Menu ────────────────────────────────────────
  static const navItem = TextStyle(color: Colors.white, fontSize: 16);

  // ── Amounts & Numbers ──────────────────────────────────────
  static const amountLarge = TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w800,
    color: Colors.white,
  );

  static const amountMedium = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w800,
  );

  static const amountSmall = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
  );

  // ── KPI Card ───────────────────────────────────────────────
  static const kpiValue = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    color: AppColors.textDark,
  );

  static const kpiLabel = TextStyle(fontSize: 12, color: Colors.grey);

  // ── Status Chips ───────────────────────────────────────────
  static const chipLabel = TextStyle(fontWeight: FontWeight.w600, fontSize: 12);

  // ── Table ─────────────────────────────────────────────────
  static const tableCell = TextStyle(fontSize: 13);

  static const tableCellBold = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
  );

  static const monospace = TextStyle(fontFamily: 'monospace', fontSize: 12);
}
