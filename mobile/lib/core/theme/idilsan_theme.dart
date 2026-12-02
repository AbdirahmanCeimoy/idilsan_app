import 'package:flutter/material.dart';

/// Centralized theme tokens as a Flutter [ThemeExtension].
///
/// Brand (blue / cyan / orange / semantics) are IDENTICAL in both modes —
/// only surfaces + text swap. Access from any widget via `context.colors`.
@immutable
class IdilsanColors extends ThemeExtension<IdilsanColors> {
  // Surfaces / text
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textOnPrimary;
  final Color primarySoft; // used as selected / soft-chip background

  // Brand (same in both modes)
  final Color primary;
  final Color secondary;
  final Color accent;

  // Semantic
  final Color success;
  final Color warning;
  final Color error;
  final Color successSoft;
  final Color warningSoft;
  final Color errorSoft;

  const IdilsanColors({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textOnPrimary,
    required this.primarySoft,
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.success,
    required this.warning,
    required this.error,
    required this.successSoft,
    required this.warningSoft,
    required this.errorSoft,
  });

  /// IDILSAN Official Brand Design System v1.0 — Light
  static const light = IdilsanColors(
    background: Color(0xFFF4F7F9),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFFFFFFF),
    border: Color(0xFFE5EBF0),
    textPrimary: Color(0xFF202A35),
    textSecondary: Color(0xFF7A8794),
    textOnPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFEAF6FF),
    primary: Color(0xFF168CF5),
    secondary: Color(0xFF59C8F4),
    accent: Color(0xFFFF853D),
    success: Color(0xFF16A36A),
    warning: Color(0xFFF5A623),
    error: Color(0xFFE5484D),
    successSoft: Color(0xFFE6F6EF),
    warningSoft: Color(0xFFFEF3E0),
    errorSoft: Color(0xFFFCE7E8),
  );

  /// Dark palette per user spec: Navy #121C29, card #1C2938, elevated #263747.
  static const dark = IdilsanColors(
    background: Color(0xFF121C29),
    surface: Color(0xFF1C2938),
    surfaceElevated: Color(0xFF263747),
    border: Color(0xFF344556),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFA8B6C5),
    textOnPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFF14283D),
    primary: Color(0xFF168CF5),
    secondary: Color(0xFF59C8F4),
    accent: Color(0xFFFF853D),
    success: Color(0xFF16A36A),
    warning: Color(0xFFF5A623),
    error: Color(0xFFE5484D),
    successSoft: Color(0xFF1D3B2D),
    warningSoft: Color(0xFF3B2F1A),
    errorSoft: Color(0xFF3B1C1E),
  );

  /// Primary brand gradient used on hero buttons / highlighted headers.
  LinearGradient get primaryGradient => const LinearGradient(
        colors: [Color(0xFF168CF5), Color(0xFF59C8F4)],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      );

  @override
  IdilsanColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textOnPrimary,
    Color? primarySoft,
    Color? primary,
    Color? secondary,
    Color? accent,
    Color? success,
    Color? warning,
    Color? error,
    Color? successSoft,
    Color? warningSoft,
    Color? errorSoft,
  }) =>
      IdilsanColors(
        background: background ?? this.background,
        surface: surface ?? this.surface,
        surfaceElevated: surfaceElevated ?? this.surfaceElevated,
        border: border ?? this.border,
        textPrimary: textPrimary ?? this.textPrimary,
        textSecondary: textSecondary ?? this.textSecondary,
        textOnPrimary: textOnPrimary ?? this.textOnPrimary,
        primarySoft: primarySoft ?? this.primarySoft,
        primary: primary ?? this.primary,
        secondary: secondary ?? this.secondary,
        accent: accent ?? this.accent,
        success: success ?? this.success,
        warning: warning ?? this.warning,
        error: error ?? this.error,
        successSoft: successSoft ?? this.successSoft,
        warningSoft: warningSoft ?? this.warningSoft,
        errorSoft: errorSoft ?? this.errorSoft,
      );

  @override
  IdilsanColors lerp(covariant ThemeExtension<IdilsanColors>? other, double t) {
    if (other is! IdilsanColors) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return IdilsanColors(
      background: c(background, other.background),
      surface: c(surface, other.surface),
      surfaceElevated: c(surfaceElevated, other.surfaceElevated),
      border: c(border, other.border),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      textOnPrimary: c(textOnPrimary, other.textOnPrimary),
      primarySoft: c(primarySoft, other.primarySoft),
      primary: c(primary, other.primary),
      secondary: c(secondary, other.secondary),
      accent: c(accent, other.accent),
      success: c(success, other.success),
      warning: c(warning, other.warning),
      error: c(error, other.error),
      successSoft: c(successSoft, other.successSoft),
      warningSoft: c(warningSoft, other.warningSoft),
      errorSoft: c(errorSoft, other.errorSoft),
    );
  }
}

/// `context.colors.background` — the one entry-point every widget uses.
extension IdilsanContextColors on BuildContext {
  IdilsanColors get colors =>
      Theme.of(this).extension<IdilsanColors>() ?? IdilsanColors.light;
}
