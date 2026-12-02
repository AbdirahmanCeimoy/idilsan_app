import 'package:flutter/material.dart';
import '../theme/app_text_styles.dart';
import '../theme/idilsan_theme.dart';

/// "Section Title ... View all" header.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? trailingLabel;
  final VoidCallback? onTrailingTap;
  final IconData? leadingIcon;
  final Color? leadingIconColor;
  final Widget? trailingSmallText;

  const SectionHeader({
    super.key,
    required this.title,
    this.trailingLabel,
    this.onTrailingTap,
    this.leadingIcon,
    this.leadingIconColor,
    this.trailingSmallText,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          if (leadingIcon != null) ...[
            Icon(leadingIcon, size: 20, color: leadingIconColor ?? c.primary),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              title,
              style: AppTextStyles.h3.copyWith(color: c.textPrimary),
            ),
          ),
          if (trailingSmallText != null) trailingSmallText!,
          if (trailingLabel != null)
            GestureDetector(
              onTap: onTrailingTap,
              child: Text(
                trailingLabel!,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: c.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
