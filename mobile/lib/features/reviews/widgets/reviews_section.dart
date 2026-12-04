import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/providers.dart';
import '../../../core/app/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/idilsan_theme.dart';
import '../data/review_model.dart';

/// Shows product/rental reviews on EquipmentDetails. Pass exactly one id.
class ReviewsSection extends ConsumerWidget {
  final String? productId;
  final String? rentalItemId;
  final double aggregateRating;
  final int totalReviews;

  const ReviewsSection({
    super.key,
    this.productId,
    this.rentalItemId,
    required this.aggregateRating,
    required this.totalReviews,
  }) : assert(productId != null || rentalItemId != null);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final async = productId != null
        ? ref.watch(productReviewsProvider(productId!))
        : ref.watch(rentalItemReviewsProvider(rentalItemId!));

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.rate_review_outlined, color: c.primary, size: 20),
              AppSpacing.wSm,
              Text(context.t('reviews'),
                  style: AppTextStyles.h4.copyWith(color: c.textPrimary)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: c.warningSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.star_rounded, color: c.warning, size: 15),
                    const SizedBox(width: 4),
                    Text(
                      '${aggregateRating.toStringAsFixed(1)}  ($totalReviews)',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: c.warning,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          AppSpacing.gapMd,
          async.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text('$e',
                  style: AppTextStyles.bodySmall
                      .copyWith(color: c.textSecondary)),
            ),
            data: (reviews) => reviews.isEmpty
                ? _emptyState(context)
                : Column(
                    children: [
                      for (int i = 0; i < reviews.length && i < 5; i++) ...[
                        _ReviewTile(review: reviews[i]),
                        if (i < reviews.length - 1 && i < 4) ...[
                          AppSpacing.gapSm,
                          Container(height: 1, color: c.border),
                          AppSpacing.gapSm,
                        ],
                      ],
                      if (reviews.length > 5) ...[
                        AppSpacing.gapMd,
                        Text(
                          '+ ${reviews.length - 5} ${context.t('moreReviews')}',
                          style: AppTextStyles.bodySmall
                              .copyWith(color: c.textSecondary),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        children: [
          Icon(Icons.chat_bubble_outline,
              color: c.textSecondary, size: 36),
          const SizedBox(height: 6),
          Text(context.t('noReviewsYet'),
              style: AppTextStyles.bodySmall
                  .copyWith(color: c.textSecondary)),
        ],
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  final ReviewModel review;
  const _ReviewTile({required this.review});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: c.primarySoft,
              child: Icon(Icons.person_outline,
                  color: c.primary, size: 18),
            ),
            AppSpacing.wSm,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        _shortId(review.userId),
                        style: AppTextStyles.labelLarge.copyWith(
                          color: c.textPrimary,
                          fontSize: 13,
                        ),
                      ),
                      if (review.isVerified) ...[
                        const SizedBox(width: 6),
                        Icon(Icons.verified_rounded,
                            size: 13, color: c.primary),
                      ],
                    ],
                  ),
                  Text(
                    _relative(review.createdAt, context),
                    style: AppTextStyles.caption
                        .copyWith(color: c.textSecondary, fontSize: 11),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 1; i <= 5; i++)
                  Icon(
                    i <= review.rating
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: i <= review.rating ? c.warning : c.border,
                    size: 14,
                  ),
              ],
            ),
          ],
        ),
        if (review.title != null && review.title!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(review.title!,
              style: AppTextStyles.labelLarge.copyWith(fontSize: 13)),
        ],
        if (review.comment != null && review.comment!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(review.comment!,
              style: AppTextStyles.bodySmall
                  .copyWith(color: c.textSecondary),
              maxLines: 4,
              overflow: TextOverflow.ellipsis),
        ],
        if (review.shopReply != null && review.shopReply!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: c.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.storefront_outlined,
                        color: c.primary, size: 14),
                    const SizedBox(width: 4),
                    Text(context.t('shopReply'),
                        style: AppTextStyles.caption.copyWith(
                          color: c.primary,
                          fontWeight: FontWeight.w700,
                        )),
                  ],
                ),
                const SizedBox(height: 4),
                Text(review.shopReply!,
                    style: AppTextStyles.bodySmall
                        .copyWith(color: c.textPrimary)),
              ],
            ),
          ),
        ],
      ],
    );
  }

  String _shortId(String id) =>
      id.length <= 6 ? id : 'User ${id.substring(0, 6)}';

  String _relative(DateTime t, BuildContext context) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return context.t('justNow');
    if (d.inHours < 1) return '${d.inMinutes}${context.t('minAgoShort')}';
    if (d.inDays < 1) return '${d.inHours}${context.t('hourAgoShort')}';
    if (d.inDays < 7) return '${d.inDays}${context.t('dayAgoShort')}';
    return '${t.day}/${t.month}/${t.year}';
  }
}
