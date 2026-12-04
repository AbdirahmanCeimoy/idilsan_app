import 'package:flutter/material.dart';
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
import 'wishlist_controller.dart';

/// Shows items the user has saved (locally). We pull product + rental catalogs
/// then filter by the saved id sets. This keeps everything offline-friendly.
class WishlistScreen extends ConsumerWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final wishlist = ref.watch(wishlistControllerProvider);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: c.textPrimary),
        title: Row(
          children: [
            Text(context.t('mySaved'),
                style: AppTextStyles.h3.copyWith(color: c.textPrimary)),
            const SizedBox(width: 8),
            if (wishlist.total > 0)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: c.primary,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${wishlist.total}',
                  style: AppTextStyles.caption.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        actions: [
          if (wishlist.total > 0)
            TextButton.icon(
              onPressed: () async {
                final go = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(context.t('clearWishlist')),
                    content: Text(context.t('clearWishlistConfirm')),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text(context.t('cancel')),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(context.t('clear')),
                      ),
                    ],
                  ),
                );
                if (go == true) {
                  await ref.read(wishlistControllerProvider.notifier).clear();
                }
              },
              icon: Icon(Icons.delete_outline, color: c.error, size: 18),
              label: Text(
                context.t('clear'),
                style: AppTextStyles.bodySmall.copyWith(
                  color: c.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: wishlist.total == 0
          ? _EmptyState()
          : _ResolvedList(wishlist: wishlist),
    );
  }
}

// ──────────────────────────────────────────────────────────────

class _ResolvedList extends ConsumerWidget {
  final WishlistState wishlist;
  const _ResolvedList({required this.wishlist});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Load the catalogs; filter to what the user saved.
    final productsAsync =
        ref.watch(productsProvider(const ProductQuery(limit: 100)));
    final rentalsAsync = ref.watch(rentalItemsProvider);

    if (productsAsync is AsyncLoading || rentalsAsync is AsyncLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final products = (productsAsync.valueOrNull ?? const <ProductModel>[])
        .where((p) => wishlist.productIds.contains(p.id))
        .toList();
    final rentals = (rentalsAsync.valueOrNull ?? const <RentalItemModel>[])
        .where((r) => wishlist.rentalIds.contains(r.id))
        .toList();

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(productsProvider);
        ref.invalidate(rentalItemsProvider);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          for (final p in products) ...[
            _SavedProductTile(product: p),
            AppSpacing.gapSm,
          ],
          for (final r in rentals) ...[
            _SavedRentalTile(rental: r),
            AppSpacing.gapSm,
          ],
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────

class _SavedProductTile extends ConsumerWidget {
  final ProductModel product;
  const _SavedProductTile({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return Dismissible(
      key: ValueKey('p-${product.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: c.error,
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) => ref
          .read(wishlistControllerProvider.notifier)
          .removeProduct(product.id),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EquipmentDetailsScreen(product: product),
          ),
        ),
        child: _TileShell(
          imageUrl:
              product.images.isNotEmpty ? product.images.first : null,
          icon: Icons.inventory_2_outlined,
          iconColor: c.primary,
          imageBg: c.primarySoft,
          name: product.name,
          price: '\$${product.price.toStringAsFixed(2)}',
          unit: '/${product.unit}',
          rating: product.rating,
          pills: [
            PillTag.cyan('Stock ${product.stock}'),
            PillTag.orange(product.condition.toUpperCase()),
          ],
        ),
      ),
    );
  }
}

class _SavedRentalTile extends ConsumerWidget {
  final RentalItemModel rental;
  const _SavedRentalTile({required this.rental});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return Dismissible(
      key: ValueKey('r-${rental.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: c.error,
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) => ref
          .read(wishlistControllerProvider.notifier)
          .removeRental(rental.id),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EquipmentDetailsScreen(rental: rental),
          ),
        ),
        child: _TileShell(
          imageUrl: rental.images.isNotEmpty ? rental.images.first : null,
          icon: Icons.agriculture_rounded,
          iconColor: Colors.white,
          imageBg: const Color(0xFFB4894F),
          name: rental.name,
          price: '\$${rental.dailyRate.toStringAsFixed(2)}',
          unit: '/${context.t('perDay').trim()}',
          rating: rental.rating,
          pills: [PillTag.solidOrange('HEAVY EQUIPMENT')],
        ),
      ),
    );
  }
}

class _TileShell extends StatelessWidget {
  final String? imageUrl;
  final IconData icon;
  final Color iconColor;
  final Color imageBg;
  final String name;
  final String price;
  final String unit;
  final double rating;
  final List<Widget> pills;

  const _TileShell({
    required this.imageUrl,
    required this.icon,
    required this.iconColor,
    required this.imageBg,
    required this.name,
    required this.price,
    required this.unit,
    required this.rating,
    required this.pills,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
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
              color: imageBg,
              borderRadius: BorderRadius.circular(12),
              image: imageUrl != null
                  ? DecorationImage(
                      image: NetworkImage(imageUrl!),
                      fit: BoxFit.cover,
                      onError: (_, __) {},
                    )
                  : null,
            ),
            alignment: Alignment.center,
            child: imageUrl == null ? Icon(icon, color: iconColor) : null,
          ),
          AppSpacing.wMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelLarge
                        .copyWith(color: c.textPrimary)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(price,
                        style: AppTextStyles.h4.copyWith(
                          color: c.primary,
                          fontSize: 15,
                        )),
                    Text(unit,
                        style: AppTextStyles.bodySmall
                            .copyWith(color: c.textSecondary)),
                    const Spacer(),
                    Icon(Icons.star_rounded, color: c.accent, size: 14),
                    const SizedBox(width: 2),
                    Text(rating.toStringAsFixed(1),
                        style: AppTextStyles.bodySmall),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: pills,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.chevron_right_rounded, color: c.textSecondary),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 40),
      children: [
        Icon(Icons.bookmark_border_rounded,
            size: 72, color: c.textSecondary),
        AppSpacing.gapLg,
        Text(
          context.t('wishlistEmpty'),
          textAlign: TextAlign.center,
          style: AppTextStyles.h3.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: 6),
        Text(
          context.t('wishlistEmptyHint'),
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMedium.copyWith(color: c.textSecondary),
        ),
      ],
    );
  }
}
