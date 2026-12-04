import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/providers.dart';
import '../../core/app/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import '../../core/widgets/pill_tag.dart';
import '../../core/widgets/product_card.dart';
import '../auth/auth_controller.dart';
import '../auth/login_screen.dart';
import '../cart/cart_controller.dart';
import '../cart/cart_screen.dart';
import '../catalog/data/product_model.dart';
import '../catalog/data/rental_item_model.dart';
import '../details/equipment_details_screen.dart';

enum BrowseMode { products, rentals, both }

/// Full-screen catalog list (used by Home "View all" links).
/// Owns its own Scaffold + AppBar + search; safe to push on any navigator.
class BrowseScreen extends ConsumerStatefulWidget {
  final String title;
  final BrowseMode mode;
  final String? categoryId;
  final String? initialSearch;

  const BrowseScreen({
    super.key,
    required this.title,
    this.mode = BrowseMode.both,
    this.categoryId,
    this.initialSearch,
  });

  @override
  ConsumerState<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends ConsumerState<BrowseScreen> {
  late final TextEditingController _searchCtl;
  String _search = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _search = widget.initialSearch ?? '';
    _searchCtl = TextEditingController(text: _search);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtl.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _search = v.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cart = ref.watch(cartControllerProvider);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: c.textPrimary),
        title: Text(widget.title,
            style: AppTextStyles.h3.copyWith(color: c.textPrimary)),
        actions: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                icon: Icon(Icons.shopping_cart_outlined, color: c.textPrimary),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CartScreen()),
                ),
              ),
              if (cart.itemCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 1),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    decoration: BoxDecoration(
                      color: c.accent,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: c.surface, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${cart.itemCount > 99 ? '99+' : cart.itemCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.md),
              child: TextField(
                controller: _searchCtl,
                onChanged: _onChanged,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: context.t('searchHint'),
                  suffixIcon: _searchCtl.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _searchCtl.clear();
                            _debounce?.cancel();
                            setState(() => _search = '');
                          },
                        ),
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(productsProvider);
                  ref.invalidate(rentalItemsProvider);
                },
                child: _ResultsList(
                  mode: widget.mode,
                  categoryId: widget.categoryId,
                  search: _search,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────

class _ResultsList extends ConsumerWidget {
  final BrowseMode mode;
  final String? categoryId;
  final String search;

  const _ResultsList({
    required this.mode,
    required this.categoryId,
    required this.search,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ProductQuery(
      limit: 30,
      categoryId: categoryId,
      search: search.isEmpty ? null : search,
    );
    final productsAsync = mode == BrowseMode.rentals
        ? const AsyncValue<List<ProductModel>>.data([])
        : ref.watch(productsProvider(q));
    final rentalsAsync = mode == BrowseMode.products
        ? const AsyncValue<List<RentalItemModel>>.data([])
        : ref.watch(rentalItemsProvider);

    if (productsAsync is AsyncLoading || rentalsAsync is AsyncLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final products = productsAsync.valueOrNull ?? const <ProductModel>[];
    var rentals = rentalsAsync.valueOrNull ?? const <RentalItemModel>[];
    if (search.isNotEmpty && mode != BrowseMode.products) {
      final s = search.toLowerCase();
      rentals = rentals.where((r) => r.name.toLowerCase().contains(s)).toList();
    }

    if (products.isEmpty && rentals.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 32),
        children: [
          Icon(Icons.inventory_2_outlined,
              size: 64, color: context.colors.textSecondary),
          AppSpacing.gapMd,
          Text(
            context.t('noMatches'),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium
                .copyWith(color: context.colors.textSecondary),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.xl),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: products.length + rentals.length,
      separatorBuilder: (_, __) => AppSpacing.gapMd,
      itemBuilder: (_, i) {
        if (i < products.length) {
          return _ProductRow(product: products[i]);
        }
        return _RentalRow(rental: rentals[i - products.length]);
      },
    );
  }
}

// ──────────────────────────────────────────────────────────────

class _ProductRow extends ConsumerWidget {
  final ProductModel product;
  const _ProductRow({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ProductCard(
      name: product.name,
      vendor: 'Shop',
      price: '\$${product.price.toStringAsFixed(2)}',
      unit: '/${product.unit}',
      rating: product.rating,
      reviews: product.totalReviews,
      tagLabel: product.condition,
      tag: PillTag.orange(product.condition.toUpperCase()),
      primaryActionLabel: context.t('addToCart'),
      primaryActionIcon: Icons.shopping_bag_outlined,
      secondaryActionLabel: context.t('viewSpecs'),
      secondaryActionIcon: Icons.visibility_outlined,
      imageUrl: product.images.isNotEmpty ? product.images.first : null,
      onPrimary: () => _addToCart(context, ref, product),
      onSecondary: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EquipmentDetailsScreen(product: product),
        ),
      ),
    );
  }
}

class _RentalRow extends StatelessWidget {
  final RentalItemModel rental;
  const _RentalRow({required this.rental});

  @override
  Widget build(BuildContext context) {
    return ProductCard(
      name: rental.name,
      vendor: 'Shop',
      price: '\$${rental.dailyRate.toStringAsFixed(2)}',
      unit: '/day',
      rating: rental.rating,
      reviews: 0,
      tagLabel: 'Rental',
      tag: PillTag.orange('RENTAL'),
      primaryActionLabel: context.t('bookNow'),
      primaryActionIcon: Icons.calendar_today_outlined,
      secondaryActionLabel: context.t('viewDetails'),
      secondaryActionIcon: Icons.info_outline_rounded,
      imageUrl: rental.images.isNotEmpty ? rental.images.first : null,
      onPrimary: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EquipmentDetailsScreen(rental: rental),
        ),
      ),
      onSecondary: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EquipmentDetailsScreen(rental: rental),
        ),
      ),
    );
  }
}

Future<void> _addToCart(
    BuildContext context, WidgetRef ref, ProductModel p) async {
  final auth = ref.read(authControllerProvider);
  if (!auth.isLoggedIn) {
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
    await ref.read(cartControllerProvider.notifier).addProduct(p.id, p.minOrder);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${p.name} added to cart')),
    );
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$e')),
    );
  }
}
