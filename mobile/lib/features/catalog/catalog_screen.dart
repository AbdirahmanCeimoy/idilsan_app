import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/providers.dart';
import '../../core/app/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import '../../core/widgets/app_header.dart';
import '../../core/widgets/pill_tag.dart';
import '../../core/widgets/primary_gradient_button.dart';
import '../../core/widgets/product_card.dart';
import '../auth/auth_controller.dart';
import '../auth/login_screen.dart';
import '../cart/cart_controller.dart';
import '../cart/cart_screen.dart';
import '../details/equipment_details_screen.dart';
import 'data/category_model.dart';
import 'data/product_model.dart';
import 'data/rental_item_model.dart';

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

/// Each tab maps to a backend filter:
///   All        → everything
///   Cement     → products where category.slug == 'cement'
///   Rentals    → all rental items
///   Steel      → products where category.slug == 'steel'
class _TabDef {
  final String label;
  final String? categorySlug; // null = all
  final bool rentalsOnly;
  const _TabDef(this.label, {this.categorySlug, this.rentalsOnly = false});
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  int _selectedTab = 0;
  final _searchCtl = TextEditingController();
  String _search = '';

  @override
  void dispose() {
    _searchCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final cart = ref.watch(cartControllerProvider);
    final materialsCatsAsync = ref.watch(categoriesProvider('material'));

    final tabs = <_TabDef>[
      _TabDef(context.t('tabAll')),
      _TabDef(context.t('tabCement'), categorySlug: 'cement'),
      _TabDef(context.t('tabEquipment'), rentalsOnly: true),
      _TabDef(context.t('tabSteel'), categorySlug: 'steel'),
    ];

    // Resolve slug → categoryId once categories are loaded.
    String? categoryId;
    final tab = tabs[_selectedTab];
    if (tab.categorySlug != null) {
      final cats = materialsCatsAsync.valueOrNull ?? const <CategoryModel>[];
      final match = cats.where((c) => c.slug == tab.categorySlug);
      categoryId = match.isNotEmpty ? match.first.id : null;
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppHeader(
            greeting:
                '${context.t('hello')} 👋 ${auth.user?.name ?? context.t('guest')}',
            title: context.t('catalogSearch'),
            onCart: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CartScreen()),
            ),
            cartCount: cart.itemCount,
          ),
          Padding(
            padding: AppSpacing.screenPadding,
            child: Row(
              children: [
                Material(
                  color: AppColors.surface,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.maybePop(context),
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(Icons.arrow_back,
                          color: AppColors.textPrimary),
                    ),
                  ),
                ),
                AppSpacing.wMd,
                Expanded(
                  child: Text(
                    context.t('popularMaterialsTools'),
                    style: AppTextStyles.h2.copyWith(fontSize: 22),
                  ),
                ),
                Material(
                  color: AppColors.primaryLight,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {},
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child:
                          Icon(Icons.tune_rounded, color: AppColors.primary),
                    ),
                  ),
                ),
              ],
            ),
          ),
          AppSpacing.gapMd,
          Padding(
            padding: AppSpacing.screenPadding,
            child: TextField(
              controller: _searchCtl,
              onChanged: (v) => setState(() => _search = v),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: context.t('searchHint'),
                suffixIcon: _search.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchCtl.clear();
                          setState(() => _search = '');
                        },
                      ),
              ),
            ),
          ),
          AppSpacing.gapMd,
          _TabsRow(
            tabs: tabs.map((t) => t.label).toList(),
            selected: _selectedTab,
            onSelect: (i) => setState(() => _selectedTab = i),
          ),
          AppSpacing.gapLg,
          Padding(
            padding: AppSpacing.screenPadding,
            child: tab.rentalsOnly
                ? _RentalList(search: _search)
                : _ProductList(
                    categoryId: categoryId,
                    search: _search,
                    includeRentals: _selectedTab == 0, // All → mix in rentals
                  ),
          ),
          AppSpacing.gapXl,
          Padding(
            padding: AppSpacing.screenPadding,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.local_shipping_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  AppSpacing.wMd,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.t('siteDelivery'),
                            style: AppTextStyles.labelLarge),
                        Text(context.t('siteDeliveryNote'),
                            style: AppTextStyles.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// PRODUCT LIST (optionally includes rentals when tab is "All")
// ============================================================
class _ProductList extends ConsumerWidget {
  final String? categoryId;
  final String search;
  final bool includeRentals;

  const _ProductList({
    required this.categoryId,
    required this.search,
    this.includeRentals = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ProductQuery(
      limit: 20,
      categoryId: categoryId,
      search: search.isEmpty ? null : search,
    );
    final prodAsync = ref.watch(productsProvider(q));
    final rentalsAsync = includeRentals
        ? ref.watch(rentalItemsProvider)
        : const AsyncValue<List<RentalItemModel>>.data([]);

    return prodAsync.when(
      loading: () => const _ListSkeleton(count: 3),
      error: (e, _) => _ErrorBox(error: e.toString()),
      data: (products) {
        final rentals = rentalsAsync.valueOrNull ?? const [];
        final total = products.length + rentals.length;
        if (total == 0) {
          return _EmptyBox(
            icon: Icons.inventory_2_outlined,
            message: context.t('noMatches'),
          );
        }
        return Column(
          children: [
            for (int i = 0; i < products.length; i++) ...[
              _productCard(context, ref, products[i]),
              if (i < products.length - 1) AppSpacing.gapMd,
            ],
            if (rentals.isNotEmpty) ...[
              if (products.isNotEmpty) AppSpacing.gapMd,
              for (int i = 0; i < rentals.length; i++) ...[
                _rentalCard(context, ref, rentals[i]),
                if (i < rentals.length - 1) AppSpacing.gapMd,
              ],
            ],
          ],
        );
      },
    );
  }

  Widget _productCard(BuildContext context, WidgetRef ref, ProductModel p) =>
      ProductCard(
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
        onPrimary: () => _onAddProductToCart(context, ref, p),
        onSecondary: () => _openProductDetails(context, p),
      );

  Widget _rentalCard(
          BuildContext context, WidgetRef ref, RentalItemModel r) =>
      ProductCard(
        name: r.name,
        vendor: 'Shop',
        price: '\$${r.dailyRate.toStringAsFixed(2)}',
        unit: '/day',
        rating: r.rating,
        reviews: 0,
        tagLabel: 'Rental',
        tag: PillTag.orange('RENTAL'),
        primaryActionLabel: context.t('bookNow'),
        primaryActionIcon: Icons.calendar_today_outlined,
        secondaryActionLabel: context.t('viewDetails'),
        secondaryActionIcon: Icons.info_outline_rounded,
        imageUrl: r.images.isNotEmpty ? r.images.first : null,
        onPrimary: () => _openRentalDetails(context, r),
        onSecondary: () => _openRentalDetails(context, r),
      );
}

// ============================================================
// RENTAL LIST (equipment tab)
// ============================================================
class _RentalList extends ConsumerWidget {
  final String search;
  const _RentalList({required this.search});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rentalsAsync = ref.watch(rentalItemsProvider);
    return rentalsAsync.when(
      loading: () => const _ListSkeleton(count: 2),
      error: (e, _) => _ErrorBox(error: e.toString()),
      data: (items) {
        var list = items;
        if (search.isNotEmpty) {
          final q = search.toLowerCase();
          list = list.where((r) => r.name.toLowerCase().contains(q)).toList();
        }
        if (list.isEmpty) {
          return _EmptyBox(
            icon: Icons.precision_manufacturing_outlined,
            message: context.t('noEquipment'),
          );
        }
        return Column(
          children: [
            for (int i = 0; i < list.length; i++) ...[
              ProductCard(
                name: list[i].name,
                vendor: 'Shop',
                price: '\$${list[i].dailyRate.toStringAsFixed(2)}',
                unit: '/day',
                rating: list[i].rating,
                reviews: 0,
                tagLabel: 'Rental',
                tag: PillTag.orange('RENTAL'),
                primaryActionLabel: context.t('bookNow'),
                primaryActionIcon: Icons.calendar_today_outlined,
                secondaryActionLabel: context.t('viewDetails'),
                secondaryActionIcon: Icons.info_outline_rounded,
                imageUrl:
                    list[i].images.isNotEmpty ? list[i].images.first : null,
                onPrimary: () => _openRentalDetails(context, list[i]),
                onSecondary: () => _openRentalDetails(context, list[i]),
              ),
              if (i < list.length - 1) AppSpacing.gapMd,
            ],
          ],
        );
      },
    );
  }
}

// ============================================================
// SHARED HELPERS
// ============================================================
void _openProductDetails(BuildContext context, ProductModel p) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => EquipmentDetailsScreen(product: p),
    ),
  );
}

void _openRentalDetails(BuildContext context, RentalItemModel r) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => EquipmentDetailsScreen(rental: r),
    ),
  );
}

Future<void> _onAddProductToCart(
    BuildContext context, WidgetRef ref, ProductModel p) async {
  final auth = ref.read(authControllerProvider);
  if (!auth.isLoggedIn) {
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign in required'),
        content: const Text('You need an account to add items to the cart.'),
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
    if (!(go ?? false) || !context.mounted) return;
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
        backgroundColor: AppColors.error,
      ),
    );
  }
}

// ============================================================
// TABS
// ============================================================
class _TabsRow extends StatelessWidget {
  final List<String> tabs;
  final int selected;
  final ValueChanged<int> onSelect;

  const _TabsRow({
    required this.tabs,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: [
          for (int i = 0; i < tabs.length; i++) ...[
            _Chip(
              label: tabs[i],
              active: i == selected,
              onTap: () => onSelect(i),
            ),
            if (i < tabs.length - 1) AppSpacing.wSm,
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _Chip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: AppTextStyles.bodyMedium.copyWith(
              color:
                  active ? AppColors.textOnPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// STATES
// ============================================================
class _ListSkeleton extends StatelessWidget {
  final int count;
  const _ListSkeleton({required this.count});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        count,
        (i) => Container(
          margin: EdgeInsets.only(bottom: i < count - 1 ? AppSpacing.md : 0),
          height: 160,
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

class _EmptyBox extends StatelessWidget {
  final IconData icon;
  final String message;
  const _EmptyBox({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: AppColors.textSecondary),
          const SizedBox(height: 10),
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
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

// Make a transparent primary gradient button available for empty-state actions.
// (kept here just for parity; not currently used but imported to avoid tree shaking)
// ignore: unused_element
Widget _spacer() => AppSpacing.gapSm;
// ignore: unused_element
Widget _primaryBtn() => const PrimaryGradientButton(label: '');
