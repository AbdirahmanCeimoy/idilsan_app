import 'package:flutter/material.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../theme/idilsan_theme.dart';

/// Pill search field with trailing filter chip.
class SearchBarField extends StatelessWidget {
  final String hint;
  final VoidCallback? onFilterTap;
  final ValueChanged<String>? onChanged;

  const SearchBarField({
    super.key,
    required this.hint,
    this.onFilterTap,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: c.border),
            ),
            child: Row(
              children: [
                Icon(Icons.search_rounded, size: 22, color: c.textSecondary),
                AppSpacing.wMd,
                Expanded(
                  child: TextField(
                    onChanged: onChanged,
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: c.textPrimary),
                    decoration: InputDecoration(
                      hintText: hint,
                      border: InputBorder.none,
                      isDense: true,
                      filled: false,
                      hintStyle: AppTextStyles.bodyMedium
                          .copyWith(color: c.textSecondary),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        AppSpacing.wMd,
        Material(
          color: c.primarySoft,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onFilterTap,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(Icons.tune_rounded, color: c.primary),
            ),
          ),
        ),
      ],
    );
  }
}
