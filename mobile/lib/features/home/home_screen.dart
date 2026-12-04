import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/providers.dart';
import '../../core/app/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import '../../core/widgets/app_header.dart';
import '../../core/widgets/category_icon_card.dart';
import '../../core/widgets/pill_tag.dart';
import '../../core/widgets/primary_gradient_button.dart';
import '../../core/widgets/product_card.dart';
import '../../core/widgets/search_bar_field.dart';
import '../../core/widgets/section_header.dart';
import '../auth/auth_controller.dart';
import '../auth/login_screen.dart';
import '../cart/cart_controller.dart';
import '../cart/cart_screen.dart';
import '../catalog/data/category_model.dart';
import '../catalog/data/product_model.dart';
import '../catalog/data/rental_item_model.dart';
import '../browse/browse_screen.dart';
import '../browse/categories_screen.dart';
import '../details/equipment_details_screen.dart';
import '../notifications/notifications_screen.dart';
import '../search/search_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final cart = ref.watch(cartControllerProvider);
    final categoriesAsync =
        ref.watch(categoriesProvider('material'));
    final rentalCategoriesAsync =
        ref.watch(categoriesProvider('rental'));
    final productsAsync = ref.watch(productsProvider(const ProductQuery(limit: 4)));
    final rentalsAsync = ref.watch(rentalItemsProvider);
    final unreadCount = ref.watch(notificationsUnreadCountProvider).maybeWhen(
          data: (n) => n,
          orElse: () => 0,
        );

    // Refresh cart when the user signs in.
    ref.listen(authControllerProvider, (prev, next) {
      if (prev?.user == null && next.user != null) {
        ref.read(cartControllerProvider.notifier).refresh();
      }
    });

    final greeting = auth.user == null
        ? '${context.t('hello')} 👋 ${context.t('guest')}'
        : '${context.t('hello')} 👋 ${auth.user!.name}';

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(categoriesProvider);
        ref.invalidate(productsProvider);
        ref.invalidate(rentalItemsProvider);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppHeader(
              greeting: greeting,
              title: context.t('marketplaceHome'),
              onCart: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CartScreen()),
              ),
              cartCount: cart.itemCount,
              hasUnread: unreadCount > 0,
              onBell: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              ),
            ),
            Padding(
              padding: AppSpacing.screenPadding,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SearchScreen()),
                ),
                child: AbsorbPointer(
                  child: SearchBarField(
                    hint: context.t('searchHint'),
                  ),
                ),
              ),
            ),
            AppSpacing.gapLg,
            const Padding(
              padding: AppSpacing.screenPadding,
              child: _HeroCard(),
            ),
            AppSpacing.gapXl,
            Padding(
              padding: AppSpacing.screenPadding,
              child: SectionHeader(
                title: context.t('constructionCategories'),
                trailingLabel: context.t('viewAll'),
                onTrailingTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const CategoriesScreen(),
                  ),
                ),
              ),
            ),
            AppSpacing.gapMd,
            _Categories(
              materialsAsync: categoriesAsync,
              rentalsAsync: rentalCategoriesAsync,
            ),
            AppSpacing.gapXl,
            Padding(
              padding: AppSpacing.screenPadding,
              child: SectionHeader(
                title: context.t('popularMaterials'),
                trailingLabel: context.t('viewAll'),
                onTrailingTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BrowseScreen(
                      title: context.t('popularMaterials'),
                      mode: BrowseMode.products,
                    ),
                  ),
                ),
              ),
            ),
            AppSpacing.gapLg,
            Padding(
              padding: AppSpacing.screenPadding,
              child: _ProductsSection(async: productsAsync),
            ),
            AppSpacing.gapXl,
            Padding(
              padding: AppSpacing.screenPadding,
              child: SectionHeader(
                title: context.t('featuredRentals'),
                leadingIcon: Icons.build_outlined,
                leadingIconColor: context.colors.primary,
                trailingLabel: context.t('viewAll'),
                onTrailingTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BrowseScreen(
                      title: context.t('featuredRentals'),
                      mode: BrowseMode.rentals,
                    ),
                  ),
                ),
              ),
            ),
            AppSpacing.gapLg,
            Padding(
              padding: AppSpacing.screenPadding,
              child: _RentalSection(
                async: rentalsAsync,
                onBook: (item) => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EquipmentDetailsScreen(rental: item),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// HERO CARD
// ============================================================
class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.primarySoft,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PillTag(
                  label: context.t('heroBadge'),
                  background: c.surface,
                  foreground: c.accent,
                  icon: Icons.local_offer_outlined,
                ),
                const SizedBox(height: 12),
                Text(context.t('heroTitle'),
                    style: AppTextStyles.h2
                        .copyWith(fontSize: 24, color: c.textPrimary)),
                const SizedBox(height: 6),
                Text(
                  context.t('heroSubtitle'),
                  style: AppTextStyles.bodyMedium
                      .copyWith(color: c.textSecondary),
                ),
                const SizedBox(height: 16),
                AccentButton(
                  label: context.t('orderSupply'),
                  icon: Icons.local_shipping_outlined,
                  onPressed: () {},
                ),
              ],
            ),
          ),
          AppSpacing.wMd,
          Expanded(
            flex: 2,
            child: Container(
              height: 110,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x15168CF5),
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: const Center(
                child: Icon(Icons.engineering_outlined,
                    color: AppColors.primary, size: 48),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// CATEGORIES — mixes material + rental for the 8-slot grid.
// Falls back to defaults while loading / on error.
// ============================================================
class _Categories extends StatelessWidget {
  final AsyncValue<List<CategoryModel>> materialsAsync;
  final AsyncValue<List<CategoryModel>> rentalsAsync;

  const _Categories({
    required this.materialsAsync,
    required this.rentalsAsync,
  });

  @override
  Widget build(BuildContext context) {
    final materials = materialsAsync.valueOrNull ?? const [];
    final rentals = rentalsAsync.valueOrNull ?? const [];
    final slots = <CategoryModel>[
      ...materials.take(7),
      if (rentals.isNotEmpty) rentals.first,
    ];
    final loading = materialsAsync.isLoading || rentalsAsync.isLoading;

    return Padding(
      padding: AppSpacing.screenPadding,
      child: loading && slots.isEmpty
          ? const _GridSkeleton(count: 8)
          : GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: slots.length.clamp(0, 8),
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                childAspectRatio: 0.65,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemBuilder: (_, i) {
                final c = slots[i];
                return CategoryIconCard(
                  icon: _iconFor(c.slug),
                  label: c.name,
                );
              },
            ),
    );
  }

  IconData _iconFor(String slug) {
    switch (slug) {
      case 'cement':
        return Icons.inventory_2_outlined;
      case 'steel':
        return Icons.linear_scale_rounded;
      case 'aggregate':
        return Icons.grain_rounded;
      case 'blocks':
        return Icons.grid_view_rounded;
      case 'electrical':
        return Icons.electric_bolt_rounded;
      case 'plumbing':
        return Icons.plumbing_rounded;
      case 'paint':
        return Icons.format_paint_outlined;
      case 'tiles':
        return Icons.dashboard_outlined;
      case 'wood':
        return Icons.park_outlined;
      case 'tools':
        return Icons.build_outlined;
      case 'doors-windows':
        return Icons.meeting_room_outlined;
      case 'generators':
      case 'excavators':
      case 'mixers':
      case 'cranes':
        return Icons.precision_manufacturing_outlined;
      default:
        return Icons.category_outlined;
    }
  }
}

// ============================================================
// PRODUCTS
// ============================================================
class _ProductsSection extends ConsumerWidget {
  final AsyncValue<List<ProductModel>> async;
  const _ProductsSection({required this.async});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return async.when(
      data: (products) {
        if (products.isEmpty) {
          return const _EmptyState(
            icon: Icons.inventory_2_outlined,
            message: 'No products yet.',
          );
        }
        return Column(
          children: [
            for (int i = 0; i < products.length.clamp(0, 2); i++) ...[
              _apiProductCard(context, ref, products[i]),
              if (i < products.length - 1 && i < 1) AppSpacing.gapMd,
            ],
          ],
        );
      },
      loading: () => const _CardSkeleton(count: 2),
      error: (e, _) => _ErrorBox(error: e.toString()),
    );
  }

  Widget _apiProductCard(BuildContext context, WidgetRef ref, ProductModel p) {
    return ProductCard(
      name: p.name,
      vendor: 'Shop',
      price: '\$${p.price.toStringAsFixed(2)}',
      unit: '/${p.unit}',
      rating: p.rating,
      reviews: p.totalReviews,
      tagLabel: p.condition,
      tag: PillTag.orange(p.condition.toUpperCase()),
      primaryActionLabel: context.t('addToCart'),
      primaryActionIcon: Icons.shopping_bag_outlined,
      secondaryActionLabel: context.t('viewSpecs'),
      secondaryActionIcon: Icons.visibility_outlined,
      imageUrl: p.images.isNotEmpty ? p.images.first : null,
      onPrimary: () => _onAddToCart(context, ref, p),
    );
  }

  Future<void> _onAddToCart(
      BuildContext context, WidgetRef ref, ProductModel p) async {
    final auth = ref.read(authControllerProvider);
    if (!auth.isLoggedIn) {
      final go = await _promptLogin(context);
      if (!context.mounted || !go) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      if (!context.mounted ||
          !ref.read(authControllerProvider).isLoggedIn) {
        return;
      }
    }
    try {
      await ref
          .read(cartControllerProvider.notifier)
          .addProduct(p.id, p.minOrder);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${p.name} added to cart'),
          action: SnackBarAction(
            label: 'View',
            textColor: Colors.white,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CartScreen()),
            ),
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Could not add: $e'),
            backgroundColor: AppColors.error),
      );
    }
  }

  Future<bool> _promptLogin(BuildContext context) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign in required'),
        content: const Text(
          'You need an account to add items to the cart.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign in'),
          ),
        ],
      ),
    );
    return res ?? false;
  }
}

// ============================================================
// RENTAL FEATURED
// ============================================================
class _RentalSection extends StatelessWidget {
  final AsyncValue<List<RentalItemModel>> async;
  final void Function(RentalItemModel) onBook;
  const _RentalSection({required this.async, required this.onBook});

  @override
  Widget build(BuildContext context) {
    return async.when(
      data: (items) {
        if (items.isEmpty) {
          return const _EmptyState(
            icon: Icons.precision_manufacturing_outlined,
            message: 'No rentals yet.',
          );
        }
        return _FeaturedRental(
            item: items.first, onBook: () => onBook(items.first));
      },
      loading: () => const _CardSkeleton(count: 1, height: 260),
      error: (e, _) => _ErrorBox(error: e.toString()),
    );
  }
}

class _FeaturedRental extends StatelessWidget {
  final RentalItemModel item;
  final VoidCallback onBook;
  const _FeaturedRental({required this.item, required this.onBook});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08202A35),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.xl)),
                child: Container(
                  height: 180,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFCFA450), Color(0xFF8D6730)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: const Center(
                    child: Icon(Icons.agriculture_rounded,
                        color: Colors.white, size: 80),
                  ),
                ),
              ),
              Positioned(
                top: 14,
                left: 14,
                child: PillTag.whiteOverlay(context.t('availableIn'),
                    icon: Icons.circle),
              ),
              if (item.requiresOperator)
                Positioned(
                  right: 14,
                  bottom: 14,
                  child: PillTag.dark(context.t('operatorIncluded'),
                      icon: Icons.verified_user_outlined),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.name,
                              style: AppTextStyles.h3.copyWith(fontSize: 18)),
                          const SizedBox(height: 4),
                          Text(
                            '${item.condition} · Qty available: ${item.quantity}',
                            style: AppTextStyles.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    AppSpacing.wMd,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '\$${item.dailyRate.toStringAsFixed(0)}',
                          style: AppTextStyles.h2.copyWith(
                            color: AppColors.primary,
                            fontSize: 22,
                          ),
                        ),
                        Text('/ day', style: AppTextStyles.bodySmall),
                      ],
                    ),
                  ],
                ),
                AppSpacing.gapMd,
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(Icons.star_rounded,
                              size: 18, color: AppColors.accent),
                          const SizedBox(width: 4),
                          Text(
                            item.rating.toStringAsFixed(2),
                            style: AppTextStyles.bodyMedium
                                .copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text('Deposit \$${item.deposit.toStringAsFixed(0)}',
                                style: AppTextStyles.bodySmall,
                                overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    PrimaryGradientButton(
                      label: context.t('rentNow'),
                      onPressed: onBook,
                      height: 42,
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

// ============================================================
// STATES
// ============================================================
class _GridSkeleton extends StatelessWidget {
  final int count;
  const _GridSkeleton({required this.count});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: count,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        childAspectRatio: 0.78,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemBuilder: (_, __) => Container(
        decoration: BoxDecoration(
          color: AppColors.primaryLight.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}

class _CardSkeleton extends StatelessWidget {
  final int count;
  final double height;
  const _CardSkeleton({required this.count, this.height = 120});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        count,
        (i) => Container(
          margin: EdgeInsets.only(bottom: i < count - 1 ? AppSpacing.md : 0),
          height: height,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: AppColors.border),
          ),
          child: const Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  const _EmptyState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 36, color: AppColors.textSecondary),
          const SizedBox(height: 8),
          Text(message, style: AppTextStyles.bodyMedium),
        ],
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  final String error;
  const _ErrorBox({required this.error});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.errorSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.wifi_off_rounded,
              color: AppColors.error, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Could not reach API: $error',
              style: AppTextStyles.bodySmall
                  .copyWith(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}
