import 'package:flutter/material.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../theme/idilsan_theme.dart';
import 'pill_tag.dart';
import 'primary_gradient_button.dart';

/// Product/rental listing card: thumbnail · title/shop/price/rating · 2 action buttons.
class ProductCard extends StatelessWidget {
  final String name;
  final String vendor;
  final String price;
  final String unit;
  final double rating;
  final int reviews;
  final String tagLabel;
  final PillTag tag;
  final String primaryActionLabel;
  final IconData primaryActionIcon;
  final String secondaryActionLabel;
  final IconData secondaryActionIcon;
  final String? imageUrl;
  final VoidCallback? onPrimary;
  final VoidCallback? onSecondary;

  const ProductCard({
    super.key,
    required this.name,
    required this.vendor,
    required this.price,
    required this.unit,
    required this.rating,
    required this.reviews,
    required this.tagLabel,
    required this.tag,
    required this.primaryActionLabel,
    required this.primaryActionIcon,
    required this.secondaryActionLabel,
    required this.secondaryActionIcon,
    this.imageUrl,
    this.onPrimary,
    this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08202A35),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Thumb(imageUrl: imageUrl),
              AppSpacing.wMd,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            style: AppTextStyles.h4.copyWith(
                              fontSize: 16,
                              color: c.textPrimary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        AppSpacing.wSm,
                        tag,
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      vendor,
                      style: AppTextStyles.bodySmall
                          .copyWith(color: c.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Text(
                                price,
                                style: AppTextStyles.h3.copyWith(
                                  color: c.primary,
                                  fontSize: 20,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  unit,
                                  style: AppTextStyles.bodySmall
                                      .copyWith(color: c.textSecondary),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.star_rounded, size: 18, color: c.accent),
                        const SizedBox(width: 4),
                        Text(
                          rating.toStringAsFixed(1),
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: c.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '($reviews)',
                          style: AppTextStyles.bodySmall
                              .copyWith(color: c.textSecondary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          AppSpacing.gapLg,
          Row(
            children: [
              Expanded(
                child: SoftButton(
                  label: secondaryActionLabel,
                  icon: secondaryActionIcon,
                  onPressed: onSecondary,
                  expand: true,
                ),
              ),
              AppSpacing.wMd,
              Expanded(
                child: PrimaryGradientButton(
                  label: primaryActionLabel,
                  icon: primaryActionIcon,
                  onPressed: onPrimary,
                  expand: true,
                  height: 44,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  final String? imageUrl;
  const _Thumb({this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: c.primarySoft,
        borderRadius: BorderRadius.circular(16),
        image: imageUrl != null
            ? DecorationImage(
                image: NetworkImage(imageUrl!),
                fit: BoxFit.cover,
                onError: (_, __) {},
              )
            : null,
      ),
      child: imageUrl == null
          ? Icon(Icons.image_outlined, color: c.primary, size: 28)
          : null,
    );
  }
}
