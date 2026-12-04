import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/providers.dart';
import '../../core/app/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import '../reviews/review_submit_screen.dart';
import 'data/order_model.dart';
import 'widgets/order_timeline.dart';

/// Shows a single order: items, address, payment, totals, cancel.
class OrderDetailScreen extends ConsumerWidget {
  final String orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final orderAsync = ref.watch(orderDetailProvider(orderId));

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: c.textPrimary),
        title: Text(
          context.t('orderDetails'),
          style: AppTextStyles.h3.copyWith(color: c.textPrimary),
        ),
      ),
      body: orderAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Text(
              e.toString(),
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(color: c.error),
            ),
          ),
        ),
        data: (order) => _Body(order: order),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  final OrderModel order;
  const _Body({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final canCancel =
        order.status == 'pending' || order.status == 'confirmed';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(order: order),
          AppSpacing.gapLg,
          OrderTimeline(
            status: order.status,
            createdAt: order.createdAt,
          ),
          AppSpacing.gapLg,
          _Section(
            title: context.t('orderItems'),
            icon: Icons.inventory_2_outlined,
            child: Column(
              children: [
                for (int i = 0; i < order.items.length; i++) ...[
                  _ItemRow(
                    item: order.items[i],
                    delivered: order.status == 'delivered',
                    orderId: order.id,
                  ),
                  if (i < order.items.length - 1) ...[
                    AppSpacing.gapSm,
                    Container(height: 1, color: c.border),
                    AppSpacing.gapSm,
                  ],
                ],
              ],
            ),
          ),
          AppSpacing.gapLg,
          _Section(
            title: context.t('paymentMethod'),
            icon: Icons.account_balance_wallet_outlined,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _methodLabel(order.paymentMethod),
                    style: AppTextStyles.labelLarge
                        .copyWith(color: c.textPrimary),
                  ),
                ),
                _PayStatusPill(status: order.paymentStatus),
              ],
            ),
          ),
          AppSpacing.gapLg,
          _Section(
            title: context.t('orderSummary'),
            icon: Icons.summarize_outlined,
            child: Column(
              children: [
                _totalRow(context, 'Subtotal', order.subtotal),
                if (order.deliveryFee > 0) ...[
                  AppSpacing.gapSm,
                  _totalRow(context, 'Delivery', order.deliveryFee),
                ],
                if (order.discount > 0) ...[
                  AppSpacing.gapSm,
                  _totalRow(context, 'Discount', -order.discount),
                ],
                AppSpacing.gapMd,
                Container(height: 1, color: c.border),
                AppSpacing.gapMd,
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Total',
                        style: AppTextStyles.h4.copyWith(color: c.textPrimary),
                      ),
                    ),
                    Text(
                      '\$${order.total.toStringAsFixed(2)}',
                      style: AppTextStyles.h2.copyWith(
                        color: c.primary,
                        fontSize: 22,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (canCancel) ...[
            AppSpacing.gapXl,
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: c.error,
                side: BorderSide(color: c.error.withValues(alpha: 0.5)),
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => _confirmCancel(context, ref),
              icon: const Icon(Icons.cancel_outlined),
              label: Text(context.t('cancelOrder')),
            ),
          ],
        ],
      ),
    );
  }

  Widget _totalRow(BuildContext context, String label, double value) {
    final c = context.colors;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.bodyMedium.copyWith(color: c.textSecondary),
          ),
        ),
        Text(
          '\$${value.toStringAsFixed(2)}',
          style: AppTextStyles.labelLarge.copyWith(color: c.textPrimary),
        ),
      ],
    );
  }

  String _methodLabel(String? m) => switch (m) {
        'evc' => 'Hormuud EVC Plus',
        'hormuud' => 'Hormuud',
        'cash' => 'Cash on Delivery',
        'bank' => 'Bank transfer',
        _ => '—',
      };

  Future<void> _confirmCancel(BuildContext context, WidgetRef ref) async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.t('cancelConfirm')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.t('cancelConfirmBody')),
            AppSpacing.gapMd,
            TextField(
              controller: reasonCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: context.t('cancelReason'),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.t('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.t('cancelOrder')),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    final reason = reasonCtrl.text.trim().isEmpty
        ? 'Customer cancelled'
        : reasonCtrl.text.trim();
    try {
      await ref.read(orderRepoProvider).cancel(order.id, reason);
      ref.invalidate(orderDetailProvider(order.id));
      ref.invalidate(myOrdersProvider);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('statusCancelled'))),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    }
  }
}

// ──────────────────────────────────────────────────────────────────────
// Header
// ──────────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final OrderModel order;
  const _Header({required this.order});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: c.primaryGradient,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '#${order.orderNumber}',
            style: AppTextStyles.h2.copyWith(color: Colors.white, fontSize: 22),
          ),
          const SizedBox(height: 4),
          Text(
            '${context.t('placedOn')} ${_fmtDate(order.createdAt)}',
            style: AppTextStyles.bodySmall
                .copyWith(color: Colors.white.withValues(alpha: 0.85)),
          ),
          AppSpacing.gapMd,
          Row(
            children: [
              _HeaderPill(status: order.status),
              AppSpacing.wSm,
              Text(
                '\$${order.total.toStringAsFixed(2)}',
                style: AppTextStyles.h2.copyWith(
                  color: Colors.white,
                  fontSize: 20,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _fmtDate(DateTime d) {
    final h = d.hour.toString().padLeft(2, '0');
    final m = d.minute.toString().padLeft(2, '0');
    return '${d.day}/${d.month}/${d.year} $h:$m';
  }
}

class _HeaderPill extends StatelessWidget {
  final String status;
  const _HeaderPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final label = switch (status) {
      'pending' => context.t('statusPending'),
      'confirmed' => context.t('statusConfirmed'),
      'processing' => context.t('statusProcessing'),
      'shipping' => context.t('statusShipping'),
      'delivered' => context.t('statusDelivered'),
      'cancelled' => context.t('statusCancelled'),
      'refunded' => context.t('statusRefunded'),
      _ => status,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label.toUpperCase(),
        style: AppTextStyles.caption.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 10,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// Section container
// ──────────────────────────────────────────────────────────────────────

class _Section extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  const _Section({
    required this.title,
    required this.icon,
    required this.child,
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
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: c.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: c.primary, size: 18),
              ),
              AppSpacing.wMd,
              Text(
                title,
                style: AppTextStyles.h4.copyWith(color: c.textPrimary),
              ),
            ],
          ),
          AppSpacing.gapMd,
          child,
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// Line item
// ──────────────────────────────────────────────────────────────────────

class _ItemRow extends StatelessWidget {
  final OrderItemModel item;
  final bool delivered;
  final String orderId;
  const _ItemRow({
    required this.item,
    required this.delivered,
    required this.orderId,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: c.primarySoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.inventory_2_outlined,
                  color: c.primary, size: 20),
            ),
            AppSpacing.wMd,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.productName,
                    style: AppTextStyles.labelLarge
                        .copyWith(color: c.textPrimary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Qty ${item.quantity} · \$${item.unitPrice.toStringAsFixed(2)}',
                    style: AppTextStyles.bodySmall
                        .copyWith(color: c.textSecondary),
                  ),
                ],
              ),
            ),
            Text(
              '\$${item.subtotal.toStringAsFixed(2)}',
              style: AppTextStyles.h4
                  .copyWith(color: c.textPrimary, fontSize: 15),
            ),
          ],
        ),
        if (delivered) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: c.primary,
                side: BorderSide(color: c.primary.withValues(alpha: 0.4)),
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ReviewSubmitScreen(
                    productId: item.productId,
                    orderId: orderId,
                    itemName: item.productName,
                  ),
                ),
              ),
              icon: const Icon(Icons.rate_review_outlined, size: 16),
              label: Text(
                context.t('writeReview'),
                style: AppTextStyles.bodySmall.copyWith(
                  color: c.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// Payment status pill
// ──────────────────────────────────────────────────────────────────────

class _PayStatusPill extends StatelessWidget {
  final String status;
  const _PayStatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg, label) = switch (status) {
      'paid' => (c.successSoft, c.success, context.t('payPaid')),
      'pending' => (c.warningSoft, c.warning, context.t('payPending')),
      'failed' => (c.errorSoft, c.error, context.t('payFailed')),
      'refunded' => (c.border, c.textSecondary, context.t('payRefunded')),
      _ => (c.border, c.textSecondary, status),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label.toUpperCase(),
        style: AppTextStyles.caption.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
          fontSize: 10,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
