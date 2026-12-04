import 'package:flutter/material.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../theme/idilsan_theme.dart';

/// Top header with square logo placeholder + greeting + optional cart/bell + avatar.
class AppHeader extends StatelessWidget {
  final String greeting;
  final String title;
  final VoidCallback? onBack;
  final VoidCallback? onMore;
  final bool showBell;
  final bool hasUnread;
  final VoidCallback? onBell;
  final VoidCallback? onCart;
  final int? cartCount;

  const AppHeader({
    super.key,
    required this.greeting,
    required this.title,
    this.onBack,
    this.onMore,
    this.showBell = true,
    this.hasUnread = true,
    this.onBell,
    this.onCart,
    this.cartCount,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          if (onBack != null) ...[
            _CircleIconButton(icon: Icons.arrow_back, onTap: onBack!),
            AppSpacing.wSm,
          ] else ...[
            Container(
              width: 64,
              height: 44,
              decoration: BoxDecoration(
                color: c.surfaceElevated,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              alignment: Alignment.center,
              child: Text(
                'img',
                style: AppTextStyles.caption.copyWith(color: c.textPrimary),
              ),
            ),
            AppSpacing.wMd,
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: AppTextStyles.h3.copyWith(color: c.textPrimary),
                ),
              ],
            ),
          ),
          if (onCart != null) ...[
            Stack(
              clipBehavior: Clip.none,
              children: [
                _CircleIconButton(
                  icon: Icons.shopping_cart_outlined,
                  onTap: onCart!,
                ),
                if ((cartCount ?? 0) > 0)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      constraints:
                          const BoxConstraints(minWidth: 18, minHeight: 18),
                      decoration: BoxDecoration(
                        color: c.accent,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: c.surface, width: 2),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${cartCount! > 99 ? '99+' : cartCount}',
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            AppSpacing.wSm,
          ],
          if (showBell)
            Stack(
              clipBehavior: Clip.none,
              children: [
                _CircleIconButton(
                  icon: Icons.notifications_none_rounded,
                  onTap: onBell ?? () {},
                ),
                if (hasUnread)
                  Positioned(
                    right: 6,
                    top: 6,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: c.accent,
                        shape: BoxShape.circle,
                        border: Border.all(color: c.surface, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
          if (onMore != null) ...[
            AppSpacing.wSm,
            _CircleIconButton(icon: Icons.more_vert, onTap: onMore!),
          ],
          AppSpacing.wSm,
          CircleAvatar(
            radius: 22,
            backgroundColor: c.border,
            child: Icon(Icons.person, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.surface,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 22, color: c.textPrimary),
        ),
      ),
    );
  }
}
