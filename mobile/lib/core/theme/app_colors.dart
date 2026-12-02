import 'package:flutter/material.dart';

/// IDILSAN Official Brand Colors v1.0
///
/// NEVER hardcode a hex colour anywhere else in the app.
/// Every colour used in the UI must come from this file.
///
/// Source of truth: memory/idilsan-design-system.md
class AppColors {
  AppColors._();

  // ============================================================
  // BRAND
  // ============================================================

  /// Main brand — buttons, links, active tabs
  static const Color primary = Color(0xFF168CF5);

  /// Secondary — secondary buttons, highlights
  static const Color secondary = Color(0xFF59C8F4);

  /// Soft selected background
  static const Color primaryLight = Color(0xFFEAF6FF);

  /// Accent — promotions, badges, discounts (use sparingly)
  static const Color accent = Color(0xFFFF853D);

  /// Primary Gradient — hero buttons, headers, highlighted cards
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  // ============================================================
  // SURFACES
  // ============================================================

  /// Main scaffold background
  static const Color background = Color(0xFFF4F7F9);

  /// Cards, dialogs, sheets
  static const Color surface = Color(0xFFFFFFFF);

  /// Dividers, input borders
  static const Color border = Color(0xFFE5EBF0);

  // ============================================================
  // TEXT
  // ============================================================

  /// Headings, body
  static const Color textPrimary = Color(0xFF202A35);

  /// Descriptions, captions
  static const Color textSecondary = Color(0xFF7A8794);

  /// On primary colour (for text sitting on blue buttons)
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // ============================================================
  // SEMANTIC
  // ============================================================

  static const Color success = Color(0xFF16A36A);
  static const Color warning = Color(0xFFF5A623);
  static const Color error = Color(0xFFE5484D);

  // Soft backgrounds for status chips
  static const Color successSoft = Color(0xFFE6F6EF);
  static const Color warningSoft = Color(0xFFFEF3E0);
  static const Color errorSoft = Color(0xFFFCE7E8);
}
