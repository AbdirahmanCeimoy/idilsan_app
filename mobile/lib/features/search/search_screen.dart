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
import '../cart/cart_controller.dart';
import '../catalog/data/category_model.dart';
import '../catalog/data/product_model.dart';
import '../details/equipment_details_screen.dart';

/// Search screen with live keyword search, category chips, price range,
/// and sort options. Works for both materials and equipment products.
class SearchScreen extends ConsumerStatefulWidget {
  final String? initialQuery;

  const SearchScreen({super.key, this.initialQuery});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _searchCtrl;
  Timer? _debounce;

  String _query = '';
  String? _categoryId;
  double? _minPrice;
  double? _maxPrice;
  ProductSort _sort = ProductSort.newest;

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery?.trim() ?? '';
    _searchCtrl = TextEditingController(text: _query);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() => _query = value.trim());
    });
  }

  void _clearFilters() {
    setState(() {
      _categoryId = null;
      _minPrice = null;
      _maxPrice = null;
      _sort = ProductSort.newest;
    });
  }

  int get _activeFilterCount {
    var n = 0;
    if (_categoryId != null) n++;
    if (_minPrice != null || _maxPrice != null) n++;
    if (_sort != ProductSort.newest) n++;
    return n;
  }

  List<ProductModel> _applySort(List<ProductModel> rows) {
    final sorted = [...rows];
    switch (_sort) {
      case ProductSort.priceAsc:
        sorted.sort((a, b) => a.price.compareTo(b.price));
        break;
      case ProductSort.priceDesc:
        sorted.sort((a, b) => b.price.compareTo(a.price));
        break;
      case ProductSort.nameAsc:
        sorted.sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        break;
      case ProductSort.newest:
        // backend already returns newest first — leave alone
        break;
    }
    return sorted;
  }

  Future<void> _openFilterSheet() async {
    final applied = await showModalBottomSheet<_FilterResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FilterSheet(
        initialMinPrice: _minPrice,
        initialMaxPrice: _maxPrice,
        initialSort: _sort,
      ),
    );
    if (applied != null && mounted) {
      setState(() {
        _minPrice = applied.minPrice;
        _maxPrice = applied.maxPrice;
        _sort = applied.sort;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final categoriesAsync = ref.watch(categoriesProvider('material'));
    final productsAsync = ref.watch(productsProvider(ProductQuery(
      search: _query.isEmpty ? null : _query,
      categoryId: _categoryId,
      minPrice: _minPrice,
      maxPrice: _maxPrice,
      limit: 40,
    )));

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: c.textPrimary),
        title: Text(
          context.t('searchTitle'),
          style: AppTextStyles.h3.copyWith(color: c.textPrimary),
        ),
      ),
      body: Column(
        children: [
          // ── Search field + filter button ──
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.sm),
            child: Row(
              children: [
                Expanded(child: _SearchField(
                  controller: _searchCtrl,
                  onChanged: _onSearchChanged,
                  onClear: () {
                    _searchCtrl.clear();
                    setState(() => _query = '');
                  },
                )),
                AppSpacing.wMd,
                _FilterButton(
                  count: _activeFilterCount,
                  onTap: _openFilterSheet,
                ),
              ],
            ),
          ),

          // ── Category chips row ──
          SizedBox(
            height: 44,
            child: categoriesAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
              data: (cats) => _CategoryChips(
                categories: cats,
                selectedId: _categoryId,
                onSelect: (id) => setState(() => _categoryId = id),
              ),
            ),
          ),

          // ── Results / empty / loading ──
          Expanded(
            child: Builder(builder: (_) {
              final idle = _query.isEmpty && _activeFilterCount == 0;
              if (idle) return _EmptyPromptView();
              return productsAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                error: (e, _) => _ErrorView(message: e.toString()),
                data: (rows) {
                  if (rows.isEmpty) {
                    return _NoResultsView(onClearFilters: _clearFilters);
                  }
                  final sorted = _applySort(rows);
                  return _ResultsList(
                    products: sorted,
                    total: sorted.length,
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// Search field
// ──────────────────────────────────────────────────────────────────────

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, color: c.textSecondary, size: 20),
          AppSpacing.wSm,
          Expanded(
            child: TextField(
              controller: controller,
              autofocus: true,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: AppTextStyles.bodyMedium.copyWith(color: c.textPrimary),
              decoration: InputDecoration(
                hintText: context.t('searchStartHint'),
                border: InputBorder.none,
                isDense: true,
                hintStyle: AppTextStyles.bodyMedium
                    .copyWith(color: c.textSecondary),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            GestureDetector(
              onTap: onClear,
              child: Icon(Icons.close_rounded,
                  color: c.textSecondary, size: 20),
            ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// Filter button with badge
// ──────────────────────────────────────────────────────────────────────

class _FilterButton extends StatelessWidget {
  final int count;
  final VoidCallback onTap;

  const _FilterButton({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final active = count > 0;
    return Material(
      color: active ? c.primary : c.primarySoft,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(Icons.tune_rounded,
                  color: active ? c.textOnPrimary : c.primary, size: 22),
              if (active)
                Positioned(
                  top: 6,
                  right: 8,
                  child: Container(
                    width: 16,
                    height: 16,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.accent,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$count',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// Category chips row
// ──────────────────────────────────────────────────────────────────────

class _CategoryChips extends StatelessWidget {
  final List<CategoryModel> categories;
  final String? selectedId;
  final ValueChanged<String?> onSelect;

  const _CategoryChips({
    required this.categories,
    required this.selectedId,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
      itemCount: categories.length + 1,
      separatorBuilder: (_, __) => AppSpacing.wSm,
      itemBuilder: (_, i) {
        if (i == 0) {
          return _Chip(
            label: context.t('tabAll'),
            selected: selectedId == null,
            onTap: () => onSelect(null),
          );
        }
        final cat = categories[i - 1];
        return _Chip(
          label: cat.name,
          selected: selectedId == cat.id,
          onTap: () => onSelect(cat.id),
        );
      },
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: selected ? c.primary : c.surface,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? c.primary : c.border),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: selected ? c.textOnPrimary : c.textPrimary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// Result list
// ──────────────────────────────────────────────────────────────────────

class _ResultsList extends ConsumerWidget {
  final List<ProductModel> products;
  final int total;

  const _ResultsList({required this.products, required this.total});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.xl),
      itemCount: products.length + 1,
      separatorBuilder: (_, __) => AppSpacing.gapMd,
      itemBuilder: (_, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Text(
              '$total ${context.t('resultsCount')}',
              style: AppTextStyles.bodySmall.copyWith(
                color: c.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          );
        }
        final p = products[i - 1];
        return ProductCard(
          name: p.name,
          vendor: p.unit,
          price: '\$${p.price.toStringAsFixed(2)}',
          unit: '/ ${p.unit}',
          rating: p.rating,
          reviews: p.totalReviews,
          tagLabel: p.condition,
          tag: PillTag.blue(p.condition.toUpperCase()),
          imageUrl: p.images.isNotEmpty ? p.images.first : null,
          primaryActionLabel: context.t('addToCart'),
          primaryActionIcon: Icons.shopping_bag_outlined,
          secondaryActionLabel: context.t('viewDetails'),
          secondaryActionIcon: Icons.info_outline_rounded,
          onPrimary: () => _addToCart(context, ref, p),
          onSecondary: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => EquipmentDetailsScreen(product: p),
            ),
          ),
        );
      },
    );
  }

  Future<void> _addToCart(
    BuildContext context,
    WidgetRef ref,
    ProductModel p,
  ) async {
    try {
      await ref
          .read(cartControllerProvider.notifier)
          .addProduct(p.id, p.minOrder);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${p.name} ${context.t('addedToCart')}')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('errCouldNotAdd'))),
      );
    }
  }
}

// ──────────────────────────────────────────────────────────────────────
// Empty / error states
// ──────────────────────────────────────────────────────────────────────

class _EmptyPromptView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: c.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.search_rounded, color: c.primary, size: 32),
            ),
            AppSpacing.gapLg,
            Text(
              context.t('searchEmptyPrompt'),
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(color: c.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoResultsView extends StatelessWidget {
  final VoidCallback onClearFilters;
  const _NoResultsView({required this.onClearFilters});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inbox_outlined, color: c.textSecondary, size: 48),
            AppSpacing.gapMd,
            Text(
              context.t('searchNoResults'),
              style: AppTextStyles.h3.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              context.t('searchNoResultsBody'),
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(color: c.textSecondary),
            ),
            AppSpacing.gapLg,
            TextButton.icon(
              onPressed: onClearFilters,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(context.t('filterClear')),
            ),
          ],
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, color: c.error, size: 48),
            AppSpacing.gapMd,
            Text(
              context.t('cantReachApi'),
              style: AppTextStyles.h4.copyWith(color: c.textPrimary),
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
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// Filter bottom sheet
// ──────────────────────────────────────────────────────────────────────

class _FilterResult {
  final double? minPrice;
  final double? maxPrice;
  final ProductSort sort;
  const _FilterResult({this.minPrice, this.maxPrice, required this.sort});
}

class _FilterSheet extends StatefulWidget {
  final double? initialMinPrice;
  final double? initialMaxPrice;
  final ProductSort initialSort;

  const _FilterSheet({
    required this.initialMinPrice,
    required this.initialMaxPrice,
    required this.initialSort,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late RangeValues _priceRange;
  late ProductSort _sort;

  static const _priceMin = 0.0;
  static const _priceMax = 1000.0;

  @override
  void initState() {
    super.initState();
    _priceRange = RangeValues(
      widget.initialMinPrice ?? _priceMin,
      widget.initialMaxPrice ?? _priceMax,
    );
    _sort = widget.initialSort;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: AppSpacing.xl,
        right: AppSpacing.xl,
        top: AppSpacing.lg,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: c.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          AppSpacing.gapLg,
          Text(
            context.t('filters'),
            style: AppTextStyles.h3.copyWith(color: c.textPrimary),
          ),
          AppSpacing.gapLg,

          // Sort
          Text(
            context.t('filterSort'),
            style: AppTextStyles.labelLarge.copyWith(color: c.textSecondary),
          ),
          AppSpacing.gapSm,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in ProductSort.values)
                ChoiceChip(
                  label: Text(_sortLabel(context, s)),
                  selected: _sort == s,
                  onSelected: (_) => setState(() => _sort = s),
                ),
            ],
          ),
          AppSpacing.gapXl,

          // Price range
          Row(
            children: [
              Text(
                context.t('filterPrice'),
                style:
                    AppTextStyles.labelLarge.copyWith(color: c.textSecondary),
              ),
              const Spacer(),
              Text(
                '\$${_priceRange.start.toStringAsFixed(0)} – \$${_priceRange.end.toStringAsFixed(0)}',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: c.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          RangeSlider(
            values: _priceRange,
            min: _priceMin,
            max: _priceMax,
            divisions: 20,
            labels: RangeLabels(
              '\$${_priceRange.start.round()}',
              '\$${_priceRange.end.round()}',
            ),
            onChanged: (v) => setState(() => _priceRange = v),
          ),
          AppSpacing.gapXl,

          // Actions
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _priceRange = const RangeValues(_priceMin, _priceMax);
                      _sort = ProductSort.newest;
                    });
                  },
                  child: Text(context.t('filterClear')),
                ),
              ),
              AppSpacing.wMd,
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(
                      context,
                      _FilterResult(
                        minPrice: _priceRange.start == _priceMin
                            ? null
                            : _priceRange.start,
                        maxPrice: _priceRange.end == _priceMax
                            ? null
                            : _priceRange.end,
                        sort: _sort,
                      ),
                    );
                  },
                  child: Text(context.t('filterApply')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _sortLabel(BuildContext context, ProductSort s) {
    switch (s) {
      case ProductSort.newest:
        return context.t('sortNewest');
      case ProductSort.priceAsc:
        return context.t('sortPriceAsc');
      case ProductSort.priceDesc:
        return context.t('sortPriceDesc');
      case ProductSort.nameAsc:
        return context.t('sortNameAsc');
    }
  }
}
