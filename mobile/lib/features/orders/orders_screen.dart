import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/providers.dart';
import '../../core/app/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import '../auth/auth_controller.dart';
import '../auth/login_screen.dart';
import 'data/order_model.dart';
import 'order_detail_screen.dart';

/// Lists the signed-in user's orders, newest first.
/// For guests shows a sign-in prompt; empty for users with no history.
class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final auth = ref.watch(authControllerProvider);

    if (!auth.isLoggedIn) {
      return _GuestEmpty(onSignIn: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          ));
    }

    final ordersAsync = ref.watch(myOrdersProvider);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          context.t('yourOrders'),
          style: AppTextStyles.h3.copyWith(color: c.textPrimary),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myOrdersProvider);
          await ref.read(myOrdersProvider.future);
        },
        child: ordersAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => _ErrorView(message: e.toString()),
          data: (orders) {
            if (orders.isEmpty) return const _EmptyOrders();
            return ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: orders.length,
              separatorBuilder: (_, __) => AppSpacing.gapMd,
              itemBuilder: (_, i) => _OrderCard(order: orders[i]),
            );
          },
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// Order card
// ──────────────────────────────────────────────────────────────────────

class _OrderCard extends StatelessWidget {
  final OrderModel order;
  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OrderDetailScreen(orderId: order.id),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.receipt_long_outlined,
                        color: c.primary, size: 20),
                  ),
                  AppSpacing.wMd,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '#${order.orderNumber}',
                          style: AppTextStyles.h4.copyWith(
                            color: c.textPrimary,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatDate(order.createdAt),
                          style: AppTextStyles.bodySmall
                              .copyWith(color: c.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  _StatusPill(status: order.status),
                ],
              ),
              AppSpacing.gapMd,
              Container(height: 1, color: c.border),
              AppSpacing.gapMd,
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _paymentLabel(context, order),
                      style: AppTextStyles.bodySmall
                          .copyWith(color: c.textSecondary),
                    ),
                  ),
                  Text(
                    '\$${order.total.toStringAsFixed(2)}',
                    style: AppTextStyles.h3.copyWith(
                      color: c.primary,
                      fontSize: 20,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime d) {
    final now = DateTime.now();
    final diff = now.difference(d);
    if (diff.inDays == 0) return 'Today, ${_time(d)}';
    if (diff.inDays == 1) return 'Yesterday, ${_time(d)}';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    return '${d.day}/${d.month}/${d.year}';
  }

  String _time(DateTime d) {
    final h = d.hour.toString().padLeft(2, '0');
    final m = d.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _paymentLabel(BuildContext context, OrderModel o) {
    final method = switch (o.paymentMethod) {
      'evc' => 'EVC',
      'hormuud' => 'Hormuud',
      'cash' => 'Cash',
      'bank' => 'Bank',
      _ => '—',
    };
    final pay = switch (o.paymentStatus) {
      'paid' => context.t('payPaid'),
      'pending' => context.t('payPending'),
      'failed' => context.t('payFailed'),
      'refunded' => context.t('payRefunded'),
      _ => o.paymentStatus,
    };
    return '$method · $pay';
  }
}

// ──────────────────────────────────────────────────────────────────────
// Status pill
// ──────────────────────────────────────────────────────────────────────

class _StatusPill extends StatelessWidget {
  final String status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg, label) = switch (status) {
      'pending' => (c.warningSoft, c.warning, context.t('statusPending')),
      'confirmed' => (c.primarySoft, c.primary, context.t('statusConfirmed')),
      'processing' => (c.primarySoft, c.primary, context.t('statusProcessing')),
      'shipping' => (c.primarySoft, c.primary, context.t('statusShipping')),
      'delivered' => (c.successSoft, c.success, context.t('statusDelivered')),
      'cancelled' => (c.errorSoft, c.error, context.t('statusCancelled')),
      'refunded' => (c.border, c.textSecondary, context.t('statusRefunded')),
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

// ──────────────────────────────────────────────────────────────────────
// Empty + guest states
// ──────────────────────────────────────────────────────────────────────

class _EmptyOrders extends StatelessWidget {
  const _EmptyOrders();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListView(
      // keeps RefreshIndicator working
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.15),
        Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: c.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.receipt_long_outlined, color: c.primary, size: 48),
          ),
        ),
        AppSpacing.gapLg,
        Center(
          child: Text(
            context.t('ordersEmpty'),
            style: AppTextStyles.h2.copyWith(color: c.textPrimary),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48),
          child: Text(
            context.t('ordersEmptyBody'),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(color: c.textSecondary),
          ),
        ),
      ],
    );
  }
}

class _GuestEmpty extends StatelessWidget {
  final VoidCallback onSignIn;
  const _GuestEmpty({required this.onSignIn});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: c.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.lock_outline, color: c.primary, size: 48),
              ),
              AppSpacing.gapLg,
              Text(
                context.t('yourOrders'),
                style: AppTextStyles.h2.copyWith(color: c.textPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                context.t('notSignedIn'),
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(color: c.textSecondary),
              ),
              AppSpacing.gapXl,
              FilledButton.icon(
                onPressed: onSignIn,
                icon: const Icon(Icons.login_rounded),
                label: Text(context.t('signIn')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  const _ErrorView({required this.message});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.15),
        Center(
          child: Icon(Icons.wifi_off_rounded, color: c.error, size: 48),
        ),
        AppSpacing.gapMd,
        Center(
          child: Text(
            context.t('cantReachApi'),
            style: AppTextStyles.h4.copyWith(color: c.textPrimary),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          message,
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
        ),
      ],
    );
  }
}
