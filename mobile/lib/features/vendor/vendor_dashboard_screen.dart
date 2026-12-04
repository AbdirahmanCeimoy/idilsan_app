import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/providers.dart';
import '../../core/app/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import '../orders/data/order_model.dart';
import '../orders/order_detail_screen.dart';
import '../shops/data/shop_model.dart';
import 'add_product_screen.dart';
import 'add_rental_screen.dart';
import 'create_shop_screen.dart';
import 'my_products_screen.dart';
import 'my_rentals_screen.dart';

/// Vendor-only dashboard: shop header, stats, recent orders with quick
/// status-advance actions, and a FAB to add a new product.
class VendorDashboardScreen extends ConsumerWidget {
  const VendorDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final shopAsync = ref.watch(myShopProvider);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: c.textPrimary),
        title: Text(
          context.t('vendorDashboard'),
          style: AppTextStyles.h3.copyWith(color: c.textPrimary),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: c.primary,
        foregroundColor: Colors.white,
        onPressed: () => _showAddSheet(context, ref),
        icon: const Icon(Icons.add),
        label: Text(context.t('addListing')),
      ),
      body: shopAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _ShopError(
          message: '$e',
          onCreate: () async {
            final created = await Navigator.push<bool>(
              context,
              MaterialPageRoute(builder: (_) => const CreateShopScreen()),
            );
            if (created == true) {
              ref.invalidate(myShopProvider);
            }
          },
        ),
        data: (shop) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(myShopProvider);
            ref.invalidate(vendorOrdersProvider);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              _ShopHeader(shop: shop),
              AppSpacing.gapLg,
              _StatsRow(shop: shop),
              AppSpacing.gapLg,
              _QuickActions(),
              AppSpacing.gapLg,
              Row(
                children: [
                  Icon(Icons.local_shipping_outlined,
                      size: 20, color: c.primary),
                  const SizedBox(width: 8),
                  Text(context.t('incomingOrders'),
                      style: AppTextStyles.h3.copyWith(color: c.textPrimary)),
                ],
              ),
              AppSpacing.gapSm,
              const _OrdersList(),
              // Extra space so the FAB never covers the last card.
              const SizedBox(height: 90),
            ],
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────

class _ShopHeader extends StatelessWidget {
  final ShopModel shop;
  const _ShopHeader({required this.shop});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: c.primaryGradient,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white, width: 2),
            ),
            alignment: Alignment.center,
            child: Text(
              shop.name.isEmpty
                  ? 'S'
                  : shop.name.characters.first.toUpperCase(),
              style: AppTextStyles.h2
                  .copyWith(color: Colors.white, fontSize: 24),
            ),
          ),
          AppSpacing.wMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(shop.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.h3
                              .copyWith(color: Colors.white)),
                    ),
                    if (shop.isApproved) ...[
                      const SizedBox(width: 4),
                      const Icon(Icons.verified_rounded,
                          size: 16, color: Colors.white),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _HeaderPill(
                      label: shop.status.toUpperCase(),
                      icon: Icons.verified_outlined,
                    ),
                    if (shop.plan != 'free')
                      _HeaderPill(
                        label: shop.plan.toUpperCase(),
                        icon: Icons.workspace_premium_outlined,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderPill extends StatelessWidget {
  final String label;
  final IconData icon;
  const _HeaderPill({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.white),
          const SizedBox(width: 4),
          Text(label,
              style: AppTextStyles.caption.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              )),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────

class _StatsRow extends ConsumerWidget {
  final ShopModel shop;
  const _StatsRow({required this.shop});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(vendorOrdersProvider);
    final orders = ordersAsync.valueOrNull ?? const <OrderModel>[];
    final pending = orders
        .where((o) => o.status == 'pending' || o.status == 'confirmed')
        .length;

    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.attach_money_rounded,
            label: context.t('totalSales'),
            value: '\$${shop.totalSales.toStringAsFixed(0)}',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            icon: Icons.star_rounded,
            label: context.t('rating'),
            value:
                '${shop.rating.toStringAsFixed(1)}  (${shop.totalReviews})',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            icon: Icons.schedule_outlined,
            label: context.t('pendingOrders'),
            value: '$pending',
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: c.primary),
          const SizedBox(height: 6),
          Text(value,
              style: AppTextStyles.h4.copyWith(color: c.textPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(label,
              style: AppTextStyles.caption.copyWith(
                color: c.textSecondary,
                fontSize: 10,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────

class _OrdersList extends ConsumerWidget {
  const _OrdersList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final async = ref.watch(vendorOrdersProvider);
    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(20),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(12),
        child: Text('$e',
            style: AppTextStyles.bodySmall
                .copyWith(color: c.textSecondary)),
      ),
      data: (orders) {
        if (orders.isEmpty) {
          return _NoOrdersCard();
        }
        return Column(
          children: [
            for (final o in orders.take(10)) ...[
              _OrderCard(order: o),
              AppSpacing.gapSm,
            ],
          ],
        );
      },
    );
  }
}

class _OrderCard extends ConsumerWidget {
  final OrderModel order;
  const _OrderCard({required this.order});

  String? _nextStatus(String current) {
    switch (current) {
      case 'pending':
        return 'confirmed';
      case 'confirmed':
        return 'processing';
      case 'processing':
        return 'shipping';
      case 'shipping':
        return 'delivered';
      default:
        return null;
    }
  }

  String _nextLabel(String next, BuildContext context) {
    switch (next) {
      case 'confirmed':
        return context.t('confirmOrder');
      case 'processing':
        return context.t('markProcessing');
      case 'shipping':
        return context.t('markShipping');
      case 'delivered':
        return context.t('markDelivered');
      default:
        return next;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final next = _nextStatus(order.status);
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OrderDetailScreen(orderId: order.id),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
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
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: c.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.receipt_long_outlined,
                      color: c.primary, size: 18),
                ),
                AppSpacing.wMd,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order.orderNumber,
                          style: AppTextStyles.labelLarge
                              .copyWith(color: c.textPrimary)),
                      const SizedBox(height: 2),
                      Text(
                        '${order.items.length} items  ·  '
                        '\$${order.total.toStringAsFixed(2)}',
                        style: AppTextStyles.bodySmall
                            .copyWith(color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
                _StatusPill(status: order.status),
              ],
            ),
            if (next != null) ...[
              AppSpacing.gapSm,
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
                  onPressed: () async {
                    try {
                      await ref
                          .read(orderRepoProvider)
                          .advanceStatus(order.id, next);
                      ref.invalidate(vendorOrdersProvider);
                      ref.invalidate(orderDetailProvider(order.id));
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${order.orderNumber} → $next')),
                      );
                    } catch (e) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('$e')),
                      );
                    }
                  },
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  label: Text(
                    _nextLabel(next, context),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: c.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg) = switch (status) {
      'pending' => (c.warningSoft, c.warning),
      'confirmed' => (c.primarySoft, c.primary),
      'processing' => (c.primarySoft, c.primary),
      'shipping' => (c.primarySoft, c.primary),
      'delivered' => (c.successSoft, c.success),
      'cancelled' => (c.errorSoft, c.error),
      'refunded' => (c.border, c.textSecondary),
      _ => (c.border, c.textSecondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.toUpperCase(),
        style: AppTextStyles.caption.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _NoOrdersCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          Icon(Icons.inbox_outlined, size: 48, color: c.textSecondary),
          AppSpacing.gapSm,
          Text(context.t('noIncomingOrders'),
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium
                  .copyWith(color: c.textSecondary)),
        ],
      ),
    );
  }
}

class _QuickActions extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _QuickAction(
                icon: Icons.inventory_2_outlined,
                label: context.t('myProducts'),
                color: c.primary,
                bg: c.primarySoft,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MyProductsScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickAction(
                icon: Icons.construction_rounded,
                label: context.t('myRentals'),
                color: c.secondary,
                bg: c.primarySoft,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MyRentalsScreen(),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _QuickAction(
                icon: Icons.add_circle_outline,
                label: context.t('addProduct'),
                color: c.accent,
                bg: c.warningSoft,
                onTap: () async {
                  final added = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AddProductScreen(),
                    ),
                  );
                  if (added == true) {
                    ref.invalidate(myProductsProvider);
                    ref.invalidate(productsProvider);
                  }
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickAction(
                icon: Icons.add_circle_outline,
                label: context.t('addRental'),
                color: c.accent,
                bg: c.warningSoft,
                onTap: () async {
                  final added = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AddRentalScreen(),
                    ),
                  );
                  if (added == true) {
                    ref.invalidate(myRentalsProvider);
                    ref.invalidate(rentalItemsProvider);
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

Future<void> _showAddSheet(BuildContext context, WidgetRef ref) async {
  final c = context.colors;
  await showModalBottomSheet(
    context: context,
    backgroundColor: c.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: c.border,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Text(context.t('whatToAdd'),
                textAlign: TextAlign.center,
                style: AppTextStyles.h3.copyWith(color: c.textPrimary)),
            AppSpacing.gapMd,
            _SheetTile(
              icon: Icons.inventory_2_outlined,
              label: context.t('addProduct'),
              onTap: () async {
                Navigator.pop(ctx);
                final added = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AddProductScreen(),
                  ),
                );
                if (added == true) {
                  ref.invalidate(myProductsProvider);
                  ref.invalidate(productsProvider);
                }
              },
            ),
            const SizedBox(height: 10),
            _SheetTile(
              icon: Icons.construction_rounded,
              label: context.t('addRental'),
              onTap: () async {
                Navigator.pop(ctx);
                final added = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AddRentalScreen(),
                  ),
                );
                if (added == true) {
                  ref.invalidate(myRentalsProvider);
                  ref.invalidate(rentalItemsProvider);
                }
              },
            ),
          ],
        ),
      ),
    ),
  );
}

class _SheetTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _SheetTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.background,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: c.border),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: c.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label,
                    style: AppTextStyles.labelLarge
                        .copyWith(color: c.textPrimary)),
              ),
              Icon(Icons.chevron_right_rounded, color: c.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: c.border),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.labelLarge
                      .copyWith(color: c.textPrimary, fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShopError extends StatelessWidget {
  final String message;
  final VoidCallback onCreate;
  const _ShopError({required this.message, required this.onCreate});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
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
              child: Icon(Icons.storefront_rounded,
                  size: 48, color: c.primary),
            ),
            AppSpacing.gapLg,
            Text(
              context.t('noShopYet'),
              style: AppTextStyles.h2.copyWith(color: c.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              context.t('noShopYetHint'),
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium
                  .copyWith(color: c.textSecondary),
            ),
            AppSpacing.gapLg,
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: c.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                ),
                icon: const Icon(Icons.add_business_rounded),
                label: Text(
                  context.t('createShop'),
                  style: AppTextStyles.labelLarge.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: onCreate,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
