import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/providers.dart';
import '../../core/app/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import '../../core/widgets/primary_gradient_button.dart';

/// Submit a review for either a product (with order context) or a rental.
/// Exactly one of [productId]+[orderId] OR [rentalId] must be provided.
class ReviewSubmitScreen extends ConsumerStatefulWidget {
  final String? productId;
  final String? orderId;
  final String? rentalId;
  final String itemName;

  const ReviewSubmitScreen({
    super.key,
    required this.itemName,
    this.productId,
    this.orderId,
    this.rentalId,
  }) : assert(
          (productId != null && orderId != null) || rentalId != null,
          'Provide productId+orderId OR rentalId',
        );

  @override
  ConsumerState<ReviewSubmitScreen> createState() =>
      _ReviewSubmitScreenState();
}

class _ReviewSubmitScreenState extends ConsumerState<ReviewSubmitScreen> {
  int _rating = 5;
  final _title = TextEditingController();
  final _comment = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final repo = ref.read(reviewRepoProvider);
      if (widget.productId != null) {
        await repo.createProductReview(
          orderId: widget.orderId!,
          productId: widget.productId!,
          rating: _rating,
          title: _title.text.trim(),
          comment: _comment.text.trim(),
        );
        ref.invalidate(productReviewsProvider(widget.productId!));
      } else {
        await repo.createRentalReview(
          rentalId: widget.rentalId!,
          rating: _rating,
          title: _title.text.trim(),
          comment: _comment.text.trim(),
        );
      }
      ref.invalidate(myReviewsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('reviewSubmitted'))),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: c.textPrimary),
        title: Text(
          context.t('writeReview'),
          style: AppTextStyles.h3.copyWith(color: c.textPrimary),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _ItemHeader(name: widget.itemName),
          AppSpacing.gapLg,
          _StarPicker(
            value: _rating,
            onChange: (v) => setState(() => _rating = v),
          ),
          AppSpacing.gapLg,
          _label(context, context.t('reviewTitle')),
          const SizedBox(height: 6),
          TextField(
            controller: _title,
            maxLength: 120,
            decoration: InputDecoration(
              hintText: context.t('reviewTitleHint'),
              counterText: '',
            ),
          ),
          AppSpacing.gapMd,
          _label(context, context.t('reviewComment')),
          const SizedBox(height: 6),
          TextField(
            controller: _comment,
            maxLines: 5,
            minLines: 4,
            maxLength: 2000,
            decoration: InputDecoration(
              hintText: context.t('reviewCommentHint'),
              alignLabelWithHint: true,
            ),
          ),
          if (_error != null) ...[
            AppSpacing.gapMd,
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.errorSoft,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: c.error, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(_error!,
                        style: AppTextStyles.bodySmall
                            .copyWith(color: c.error)),
                  ),
                ],
              ),
            ),
          ],
          AppSpacing.gapLg,
          PrimaryGradientButton(
            label: _submitting
                ? context.t('submitting')
                : context.t('submitReview'),
            icon: Icons.send_outlined,
            onPressed: _submitting ? null : _submit,
            expand: true,
            height: 54,
          ),
        ],
      ),
    );
  }

  Widget _label(BuildContext context, String text) => Text(
        text,
        style: AppTextStyles.labelLarge.copyWith(
          fontSize: 13,
          color: context.colors.textSecondary,
        ),
      );
}

// ──────────────────────────────────────────────────────────────

class _ItemHeader extends StatelessWidget {
  final String name;
  const _ItemHeader({required this.name});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: c.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.rate_review_outlined,
                color: c.primary, size: 22),
          ),
          AppSpacing.wMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.t('reviewingItem'),
                    style: AppTextStyles.bodySmall
                        .copyWith(color: c.textSecondary)),
                Text(name,
                    style: AppTextStyles.h4.copyWith(color: c.textPrimary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StarPicker extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChange;
  const _StarPicker({required this.value, required this.onChange});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const labels = [
      'Poor',
      'Fair',
      'Good',
      'Very Good',
      'Excellent',
    ];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          Text(context.t('howWouldYouRate'),
              style: AppTextStyles.h4.copyWith(color: c.textPrimary)),
          AppSpacing.gapMd,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (int i = 1; i <= 5; i++)
                GestureDetector(
                  onTap: () => onChange(i),
                  child: AnimatedScale(
                    scale: i == value ? 1.15 : 1.0,
                    duration: const Duration(milliseconds: 160),
                    child: Icon(
                      i <= value
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: i <= value ? c.warning : c.border,
                      size: 46,
                    ),
                  ),
                ),
            ],
          ),
          AppSpacing.gapSm,
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: Text(
              labels[value - 1],
              key: ValueKey(value),
              style: AppTextStyles.labelLarge.copyWith(
                color: c.warning,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
