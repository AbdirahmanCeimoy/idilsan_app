import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/providers.dart';
import '../../core/app/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import '../../core/widgets/pill_tag.dart';
import '../catalog/data/product_model.dart';
import '../catalog/data/rental_item_model.dart';
import '../details/equipment_details_screen.dart';
import 'data/shop_model.dart';

/// Public shop profile: hero header with logo/cover + rating, action buttons,
/// contact row, then two tabs (Products / Rentals) listing everything the shop
/// sells.
class ShopProfileScreen extends ConsumerStatefulWidget {
  final String shopId;
  const ShopProfileScreen({super.key, required this.shopId});

  @override
  ConsumerState<ShopProfileScreen> createState() => _ShopProfileScreenState();
}

class _ShopProfileScreenState extends ConsumerState<ShopProfileScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shopAsync = ref.watch(shopDetailProvider(widget.shopId));

    return Scaffold(
      backgroundColor: c.background,
      body: shopAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _ErrorView(error: e, onRetry: () {
          ref.invalidate(shopDetailProvider(widget.shopId));
        }),
        data: (shop) => _buildContent(shop),
      ),
    );
  }

  Widget _buildContent(ShopModel shop) {
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(shopDetailProvider(widget.shopId));
        ref.invalidate(shopProductsProvider(widget.shopId));
        ref.invalidate(shopRentalsProvider(widget.shopId));
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          _SliverHeader(shop: shop),
          SliverToBoxAdapter(
            child: Padding(
              padding: AppSpacing.screenPadding,
              child: _ContactBar(shop: shop),
            ),
          ),
          SliverToBoxAdapter(child: AppSpacing.gapLg),
          SliverToBoxAdapter(
            child: Padding(
              padding: AppSpacing.screenPadding,
              child: _TabsSegment(
                tabs: [
                  context.t('shopProducts'),
                  context.t('shopRentals'),
                ],
                selected: _tab,
                onChange: (i) => setState(() => _tab = i),
              ),
            ),
          ),
          SliverToBoxAdapter(child: AppSpacing.gapLg),
          if (_tab == 0)
            _ProductsSliver(shopId: widget.shopId)
          else
            _RentalsSliver(shopId: widget.shopId),
          SliverToBoxAdapter(child: AppSpacing.gapXl),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Hero header (gradient cover + logo + rating)
// ──────────────────────────────────────────────────────────────

class _SliverHeader extends StatelessWidget {
  final ShopModel shop;
  const _SliverHeader({required this.shop});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SliverAppBar(
      pinned: true,
      expandedHeight: 260,
      backgroundColor: c.primary,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      title: Text(
        shop.name,
        style: AppTextStyles.h3.copyWith(color: Colors.white),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: c.primaryGradient,
                  image: shop.coverUrl != null
                      ? DecorationImage(
                          image: NetworkImage(shop.coverUrl!),
                          fit: BoxFit.cover,
                          colorFilter: ColorFilter.mode(
                            Colors.black.withValues(alpha: 0.35),
                            BlendMode.darken,
                          ),
                          onError: (_, __) {},
                        )
                      : null,
                ),
              ),
            ),
            Positioned(
              left: AppSpacing.lg,
              right: AppSpacing.lg,
              bottom: AppSpacing.lg,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _ShopLogo(url: shop.logoUrl, fallback: shop.name),
                  AppSpacing.wMd,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                shop.name,
                                style: AppTextStyles.h2.copyWith(
                                  color: Colors.white,
                                  fontSize: 22,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            if (shop.isApproved)
                              const Icon(Icons.verified_rounded,
                                  color: Colors.white, size: 18),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.place_outlined,
                                color: Colors.white70, size: 14),
                            const SizedBox(width: 2),
                            Flexible(
                              child: Text(
                                shop.locationLine,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: Colors.white70,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _HeaderPill(
                              icon: Icons.star_rounded,
                              label:
                                  '${shop.rating.toStringAsFixed(1)}  (${shop.totalReviews})',
                            ),
                            const SizedBox(width: 6),
                            if (shop.plan != 'free')
                              _HeaderPill(
                                icon: Icons.workspace_premium_outlined,
                                label: shop.plan.toUpperCase(),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShopLogo extends StatelessWidget {
  final String? url;
  final String fallback;
  const _ShopLogo({required this.url, required this.fallback});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 2),
        image: url != null
            ? DecorationImage(
                image: NetworkImage(url!),
                fit: BoxFit.cover,
                onError: (_, __) {},
              )
            : null,
      ),
      alignment: Alignment.center,
      child: url == null
          ? Text(
              fallback.isEmpty ? 'S' : fallback.characters.first.toUpperCase(),
              style: AppTextStyles.h1
                  .copyWith(color: c.primary, fontSize: 28),
            )
          : null,
    );
  }
}

class _HeaderPill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _HeaderPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Contact bar: call · whatsapp · directions
// ──────────────────────────────────────────────────────────────

class _ContactBar extends StatelessWidget {
  final ShopModel shop;
  const _ContactBar({required this.shop});

  Future<void> _copy(BuildContext context, String value, String label) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label copied: $value')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ContactButton(
            icon: Icons.call_outlined,
            label: context.t('callShop'),
            onTap: () => _copy(context, shop.phone, context.t('phone')),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ContactButton(
            icon: Icons.chat_outlined,
            label: context.t('whatsapp'),
            onTap: shop.whatsapp == null
                ? null
                : () => _copy(context, shop.whatsapp!, 'WhatsApp'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ContactButton(
            icon: Icons.map_outlined,
            label: context.t('directions'),
            onTap: () =>
                _copy(context, shop.locationLine, context.t('directions')),
          ),
        ),
      ],
    );
  }
}

class _ContactButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _ContactButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final disabled = onTap == null;
    return Material(
      color: disabled ? c.border : c.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: c.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: 18,
                  color: disabled ? c.textSecondary : c.primary),
              const SizedBox(height: 4),
              Text(
                label,
                style: AppTextStyles.bodySmall.copyWith(
                  color: disabled ? c.textSecondary : c.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Tabs segment
// ──────────────────────────────────────────────────────────────

class _TabsSegment extends StatelessWidget {
  final List<String> tabs;
  final int selected;
  final ValueChanged<int> onChange;
  const _TabsSegment({
    required this.tabs,
    required this.selected,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          for (int i = 0; i < tabs.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChange(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? c.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    tabs[i],
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: i == selected ? c.textOnPrimary : c.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Products / Rentals slivers
// ──────────────────────────────────────────────────────────────

class _ProductsSliver extends ConsumerWidget {
  final String shopId;
  const _ProductsSliver({required this.shopId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(shopProductsProvider(shopId));
    return async.when(
      loading: () => const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (e, _) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('$e'),
        ),
      ),
      data: (items) => items.isEmpty
          ? SliverToBoxAdapter(child: _EmptyTab(label: context.t('shopNoProducts')))
          : SliverPadding(
              padding: AppSpacing.screenPadding,
              sliver: SliverList.separated(
                itemCount: items.length,
                separatorBuilder: (_, __) => AppSpacing.gapMd,
                itemBuilder: (_, i) => _ShopProductTile(product: items[i]),
              ),
            ),
    );
  }
}

class _RentalsSliver extends ConsumerWidget {
  final String shopId;
  const _RentalsSliver({required this.shopId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(shopRentalsProvider(shopId));
    return async.when(
      loading: () => const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (e, _) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('$e'),
        ),
      ),
      data: (items) => items.isEmpty
          ? SliverToBoxAdapter(child: _EmptyTab(label: context.t('shopNoRentals')))
          : SliverPadding(
              padding: AppSpacing.screenPadding,
              sliver: SliverList.separated(
                itemCount: items.length,
                separatorBuilder: (_, __) => AppSpacing.gapMd,
                itemBuilder: (_, i) => _ShopRentalTile(rental: items[i]),
              ),
            ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Row tiles — compact, shop-page style
// ──────────────────────────────────────────────────────────────

class _ShopProductTile extends StatelessWidget {
  final ProductModel product;
  const _ShopProductTile({required this.product});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EquipmentDetailsScreen(product: product),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: c.border),
        ),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: c.primarySoft,
                borderRadius: BorderRadius.circular(12),
                image: product.images.isNotEmpty
                    ? DecorationImage(
                        image: NetworkImage(product.images.first),
                        fit: BoxFit.cover,
                        onError: (_, __) {},
                      )
                    : null,
              ),
              alignment: Alignment.center,
              child: product.images.isEmpty
                  ? Icon(Icons.inventory_2_outlined, color: c.primary)
                  : null,
            ),
            AppSpacing.wMd,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelLarge
                          .copyWith(color: c.textPrimary)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text('\$${product.price.toStringAsFixed(2)}',
                          style: AppTextStyles.h4.copyWith(
                            color: c.primary,
                            fontSize: 15,
                          )),
                      Text(' /${product.unit}',
                          style: AppTextStyles.bodySmall
                              .copyWith(color: c.textSecondary)),
                      const Spacer(),
                      Icon(Icons.star_rounded,
                          color: c.accent, size: 14),
                      const SizedBox(width: 2),
                      Text(product.rating.toStringAsFixed(1),
                          style: AppTextStyles.bodySmall),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      PillTag.cyan('Stock ${product.stock}'),
                      const SizedBox(width: 6),
                      PillTag.orange(product.condition.toUpperCase()),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShopRentalTile extends StatelessWidget {
  final RentalItemModel rental;
  const _ShopRentalTile({required this.rental});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EquipmentDetailsScreen(rental: rental),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: c.border),
        ),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFB4894F), Color(0xFF7A5922)],
                ),
                borderRadius: BorderRadius.circular(12),
                image: rental.images.isNotEmpty
                    ? DecorationImage(
                        image: NetworkImage(rental.images.first),
                        fit: BoxFit.cover,
                        onError: (_, __) {},
                      )
                    : null,
              ),
              alignment: Alignment.center,
              child: rental.images.isEmpty
                  ? const Icon(Icons.agriculture_rounded,
                      color: Colors.white)
                  : null,
            ),
            AppSpacing.wMd,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(rental.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelLarge
                          .copyWith(color: c.textPrimary)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text('\$${rental.dailyRate.toStringAsFixed(2)}',
                          style: AppTextStyles.h4.copyWith(
                            color: c.primary,
                            fontSize: 15,
                          )),
                      Text(' /${context.t('perDay').trim()}',
                          style: AppTextStyles.bodySmall
                              .copyWith(color: c.textSecondary)),
                      const Spacer(),
                      Icon(Icons.star_rounded,
                          color: c.accent, size: 14),
                      const SizedBox(width: 2),
                      Text(rental.rating.toStringAsFixed(1),
                          style: AppTextStyles.bodySmall),
                    ],
                  ),
                  const SizedBox(height: 4),
                  PillTag.solidOrange('HEAVY EQUIPMENT'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Empty + error views
// ──────────────────────────────────────────────────────────────

class _EmptyTab extends StatelessWidget {
  final String label;
  const _EmptyTab({required this.label});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
      child: Column(
        children: [
          Icon(Icons.inbox_outlined, size: 56, color: c.textSecondary),
          AppSpacing.gapMd,
          Text(label,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium
                  .copyWith(color: c.textSecondary)),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 56, color: c.error),
            AppSpacing.gapMd,
            Text('$error',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium
                    .copyWith(color: c.textSecondary)),
            AppSpacing.gapLg,
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(context.t('retry')),
            ),
          ],
        ),
      ),
    );
  }
}
