import 'package:flutter/material.dart';
import '../theme/app_text_styles.dart';
import '../theme/idilsan_theme.dart';

/// Colored pill badge used for tags like "Cement", "Rental", "FAST PAY".
/// Variants delegate to [PillTag.themed] which uses the current theme so they
/// stay legible in both light and dark mode.
class PillTag extends StatelessWidget {
  final String label;
  final Color? background;
  final Color? foreground;
  final IconData? icon;

  /// When one of [variant] is set, [background] and [foreground] are picked
  /// from the theme in [build]. [variant] with an explicit colour pair wins.
  final _Variant? variant;

  const PillTag({
    super.key,
    required this.label,
    this.background,
    this.foreground,
    this.icon,
  }) : variant = null;

  const PillTag._v({
    required this.label,
    required this.variant,
    this.icon,
  })  : background = null,
        foreground = null;

  factory PillTag.orange(String label) =>
      PillTag._v(label: label, variant: _Variant.orange);

  factory PillTag.solidOrange(String label) =>
      PillTag._v(label: label, variant: _Variant.solidOrange);

  factory PillTag.blue(String label) =>
      PillTag._v(label: label, variant: _Variant.blue);

  factory PillTag.cyan(String label) =>
      PillTag._v(label: label, variant: _Variant.cyan);

  factory PillTag.dark(String label, {IconData? icon}) =>
      PillTag._v(label: label, variant: _Variant.dark, icon: icon);

  factory PillTag.whiteOverlay(String label, {IconData? icon}) =>
      PillTag._v(label: label, variant: _Variant.whiteOverlay, icon: icon);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final Color bg;
    final Color fg;
    switch (variant) {
      case _Variant.orange:
        bg = const Color(0xFFFFEBDB);
        fg = c.accent;
        break;
      case _Variant.solidOrange:
        bg = c.accent;
        fg = c.textOnPrimary;
        break;
      case _Variant.blue:
        bg = c.primarySoft;
        fg = c.primary;
        break;
      case _Variant.cyan:
        bg = const Color(0xFFDBF1FB);
        fg = const Color(0xFF1F7FA8);
        break;
      case _Variant.dark:
        bg = const Color(0xDD202A35);
        fg = Colors.white;
        break;
      case _Variant.whiteOverlay:
        bg = Colors.white.withValues(alpha: 0.95);
        fg = const Color(0xFF202A35);
        break;
      case null:
        bg = background ?? c.primarySoft;
        fg = foreground ?? c.primary;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: icon == null ? 10 : 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

enum _Variant { orange, solidOrange, blue, cyan, dark, whiteOverlay }
