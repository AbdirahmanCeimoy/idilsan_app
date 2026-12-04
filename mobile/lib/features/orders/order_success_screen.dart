import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import '../../core/widgets/primary_gradient_button.dart';
import 'order_detail_screen.dart';

/// Shown after a successful checkout. Replaces the old showDialog success.
/// Accepts the raw list returned by `/api/orders/checkout` so we don't have
/// to refetch anything — we already have order numbers and totals.
class OrderSuccessScreen extends ConsumerWidget {
  final List<Map<String, dynamic>> orders;
  final String paymentMethodLabel;

  const OrderSuccessScreen({
    super.key,
    required this.orders,
    required this.paymentMethodLabel,
  });

  double get _total {
    double sum = 0;
    for (final o in orders) {
      final t = o['total'];
      if (t is num) {
        sum += t.toDouble();
      } else if (t is String) {
        sum += double.tryParse(t) ?? 0;
      }
    }
    return sum;
  }

  DateTime get _estimatedDelivery =>
      DateTime.now().add(const Duration(days: 3));

  String _formatDate(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[d.month - 1]} ${d.day}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final count = orders.length;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    AppSpacing.gapXl,
                    _CelebrationHeader(),
                    AppSpacing.gapLg,
                    Text(
                      context.t('orderPlaced'),
                      style: AppTextStyles.h1
                          .copyWith(color: c.textPrimary, fontSize: 24),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      count == 1
                          ? context.t('orderPlacedSubtitleOne')
                          : context
                              .t('orderPlacedSubtitleMany')
                              .replaceFirst('{n}', '$count'),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: c.textSecondary),
                    ),
                    AppSpacing.gapXl,
                    _SummaryCard(
                      orders: orders,
                      total: _total,
                      paymentLabel: paymentMethodLabel,
                      estDelivery: _formatDate(_estimatedDelivery),
                    ),
                    AppSpacing.gapLg,
                    _NextStepsCard(),
                  ],
                ),
              ),
            ),
            _BottomBar(
              firstOrderId: (orders.first['id'] as String?) ?? '',
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────

class _CelebrationHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 112,
      height: 112,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: c.primaryGradient,
        boxShadow: [
          BoxShadow(
            color: c.primary.withValues(alpha: 0.25),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: const Icon(
        Icons.check_rounded,
        color: Colors.white,
        size: 64,
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  final List<Map<String, dynamic>> orders;
  final double total;
  final String paymentLabel;
  final String estDelivery;

  const _SummaryCard({
    required this.orders,
    required this.total,
    required this.paymentLabel,
    required this.estDelivery,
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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _row(
            context,
            icon: Icons.receipt_long_outlined,
            label: context.t('orderNumbers'),
            value: orders
                .map((o) => '#${o['order_number']}')
                .take(2)
                .join(' · '),
            extra: orders.length > 2 ? ' +${orders.length - 2}' : null,
          ),
          const Divider(height: 24),
          _row(
            context,
            icon: Icons.payments_outlined,
            label: context.t('amountCharged'),
            value: '\$${total.toStringAsFixed(2)}',
            highlight: true,
          ),
          const Divider(height: 24),
          _row(
            context,
            icon: Icons.account_balance_wallet_outlined,
            label: context.t('paymentMethod'),
            value: paymentLabel,
          ),
          const Divider(height: 24),
          _row(
            context,
            icon: Icons.local_shipping_outlined,
            label: context.t('estimatedDelivery'),
            value: estDelivery,
          ),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    bool highlight = false,
    String? extra,
  }) {
    final c = context.colors;
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: c.primarySoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: c.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: AppTextStyles.caption.copyWith(
                    color: c.textSecondary,
                    fontSize: 11,
                  )),
              const SizedBox(height: 2),
              RichText(
                text: TextSpan(
                  text: value,
                  style: (highlight
                          ? AppTextStyles.h3.copyWith(
                              color: c.primary, fontSize: 18)
                          : AppTextStyles.labelLarge
                              .copyWith(color: c.textPrimary))
                      .copyWith(fontFamilyFallback: const ['sans-serif']),
                  children: [
                    if (extra != null)
                      TextSpan(
                        text: extra,
                        style: AppTextStyles.bodySmall
                            .copyWith(color: c.textSecondary),
                      ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ──────────────────────────────────────────────────────────────

class _NextStepsCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final steps = [
      (Icons.sms_outlined, context.t('nextStepSmsTitle'),
          context.t('nextStepSmsBody')),
      (Icons.verified_outlined, context.t('nextStepPackedTitle'),
          context.t('nextStepPackedBody')),
      (Icons.location_on_outlined, context.t('nextStepTrackTitle'),
          context.t('nextStepTrackBody')),
    ];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.t('whatHappensNext'),
              style: AppTextStyles.h4.copyWith(color: c.textPrimary)),
          AppSpacing.gapSm,
          for (int i = 0; i < steps.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == steps.length - 1 ? 0 : 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(steps[i].$1, color: c.primary, size: 14),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(steps[i].$2,
                            style: AppTextStyles.labelLarge.copyWith(
                                color: c.textPrimary, fontSize: 13)),
                        Text(steps[i].$3,
                            style: AppTextStyles.bodySmall
                                .copyWith(color: c.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────

class _BottomBar extends StatelessWidget {
  final String firstOrderId;
  const _BottomBar({required this.firstOrderId});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: c.surface,
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F202A35),
            blurRadius: 24,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryGradientButton(
            label: context.t('trackOrder'),
            icon: Icons.local_shipping_outlined,
            onPressed: firstOrderId.isEmpty
                ? null
                : () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            OrderDetailScreen(orderId: firstOrderId),
                      ),
                    ),
            expand: true,
            height: 54,
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              side: BorderSide(color: c.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
            ),
            onPressed: () {
              Navigator.of(context).popUntil((r) => r.isFirst);
            },
            child: Text(
              context.t('continueShopping'),
              style: AppTextStyles.labelLarge
                  .copyWith(color: c.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
