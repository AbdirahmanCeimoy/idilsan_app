import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/providers.dart';
import '../../core/app/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import '../../core/widgets/pill_tag.dart';
import '../browse/browse_screen.dart';
import '../catalog/data/category_model.dart';
import '../catalog/data/rental_item_model.dart';
import '../details/equipment_details_screen.dart';

/// The Rentals tab hub. Shows a search entry point, rental category
/// chips, a featured hero card, and a scrollable grid of rentals.
class RentalsHubScreen extends ConsumerStatefulWidget {
  const RentalsHubScreen({super.key});

  @override
  ConsumerState<RentalsHubScreen> createState() => _RentalsHubScreenState();
}

class _RentalsHubScreenState extends ConsumerState<RentalsHubScreen> {
  String? _categoryId;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rentalsAsync = ref.watch(rentalItemsProvider);
    final categoriesAsync = ref.watch(categoriesProvider('rental'));

    return Scaffold(
      backgroundColor: c.background,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(rentalItemsProvider);
          ref.invalidate(categoriesProvider('rental'));
          await ref.read(rentalItemsProvider.future);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _Header()),
            SliverToBoxAdapter(child: AppSpacing.gapSm),
            SliverToBoxAdapter(
              child: Padding(
                padding: AppSpacing.screenPadding,
                child: _SearchEntry(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const BrowseScreen(
                        title: 'Rentals',
                        mode: BrowseMode.rentals,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(child: AppSpacing.gapLg),
            SliverToBoxAdapter(
              child: Padding(
                padding: AppSpacing.screenPadding,
                child: _FeaturedHero(),
              ),
            ),
            SliverToBoxAdapter(child: AppSpacing.gapLg),
            SliverToBoxAdapter(
              child: Padding(
                padding: AppSpacing.screenPadding,
                child: _SectionTitle(
                    title: context.t('rentalCategoriesTitle'),
                    icon: Icons.category_outlined),
              ),
            ),
            SliverToBoxAdapter(child: AppSpacing.gapSm),
            SliverToBoxAdapter(
              child: categoriesAsync.when(
                loading: () => const SizedBox(
                  height: 44,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, __) => const SizedBox.shrink(),
                data: (cats) => _CategoryChips(
                  categories: cats,
                  selectedId: _categoryId,
                  onPick: (id) => setState(() => _categoryId = id),
                ),
              ),
            ),
            SliverToBoxAdapter(child: AppSpacing.gapLg),
            SliverToBoxAdapter(
              child: Padding(
                padding: AppSpacing.screenPadding,
                child: _SectionTitle(
                    title: context.t('availableNow'),
                    icon: Icons.construction_rounded),
              ),
            ),
            SliverToBoxAdapter(child: AppSpacing.gapSm),
            rentalsAsync.when(
              loading: () => const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('$e',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: c.textSecondary)),
                ),
              ),
              data: (items) {
                final filtered = _categoryId == null
                    ? items
                    : items.where((r) => r.categoryId == _categoryId).toList();
                if (filtered.isEmpty) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: _EmptyState(),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.xl),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.72,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => _RentalTile(item: filtered[i]),
                      childCount: filtered.length,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.sm),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: c.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.precision_manufacturing_outlined,
                color: c.primary),
          ),
          AppSpacing.wMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.t('rentalsHubTitle'),
                    style: AppTextStyles.h2.copyWith(color: c.textPrimary)),
                Text(context.t('rentalsHubSubtitle'),
                    style: AppTextStyles.bodySmall
                        .copyWith(color: c.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchEntry extends StatelessWidget {
  final VoidCallback onTap;
  const _SearchEntry({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: c.border),
        ),
        child: Row(
          children: [
            Icon(Icons.search_rounded, color: c.textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                context.t('rentalsSearchHint'),
                style: AppTextStyles.bodyMedium
                    .copyWith(color: c.textSecondary),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: c.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _FeaturedHero extends StatelessWidget {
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    context.t('rentByDay').toUpperCase(),
                    style: AppTextStyles.caption.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                AppSpacing.gapSm,
                Text(
                  context.t('rentalsHeroTitle'),
                  style: AppTextStyles.h3.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  context.t('rentalsHeroSub'),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          AppSpacing.wMd,
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.agriculture_rounded,
                color: Colors.white, size: 40),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionTitle({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Icon(icon, size: 18, color: c.primary),
        const SizedBox(width: 8),
        Text(title,
            style: AppTextStyles.h3.copyWith(color: c.textPrimary)),
      ],
    );
  }
}

class _CategoryChips extends StatelessWidget {
  final List<CategoryModel> categories;
  final String? selectedId;
  final ValueChanged<String?> onPick;

  const _CategoryChips({
    required this.categories,
    required this.selectedId,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: AppSpacing.screenPadding,
        itemCount: categories.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          if (i == 0) {
            return _Chip(
              label: context.t('allCategories'),
              selected: selectedId == null,
              onTap: () => onPick(null),
            );
          }
          final cat = categories[i - 1];
          return _Chip(
            label: cat.name,
            selected: selectedId == cat.id,
            onTap: () => onPick(cat.id),
            color: c.primary,
          );
        },
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accent = color ?? c.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? accent : c.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? accent : c.border,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelLarge.copyWith(
            color: selected ? Colors.white : c.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────

class _RentalTile extends StatelessWidget {
  final RentalItemModel item;
  const _RentalTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EquipmentDetailsScreen(rental: item),
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: c.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 120,
              decoration: BoxDecoration(
                color: c.primarySoft,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppRadius.lg),
                  topRight: Radius.circular(AppRadius.lg),
                ),
                image: item.images.isNotEmpty
                    ? DecorationImage(
                        image: NetworkImage(item.images.first),
                        fit: BoxFit.cover,
                        onError: (_, __) {},
                      )
                    : null,
              ),
              alignment: Alignment.center,
              child: item.images.isEmpty
                  ? Icon(Icons.construction_rounded,
                      color: c.primary, size: 36)
                  : null,
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (item.requiresOperator)
                        PillTag.orange('OP INCL'),
                      if (item.requiresOperator) const SizedBox(width: 4),
                      if (item.quantity > 0)
                        PillTag.cyan('AVAILABLE')
                      else
                        PillTag.orange('BOOKED'),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelLarge
                        .copyWith(color: c.textPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.condition.toUpperCase(),
                    style: AppTextStyles.caption
                        .copyWith(color: c.textSecondary),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('\$${item.dailyRate.toStringAsFixed(0)}',
                          style: AppTextStyles.h3.copyWith(
                              color: c.primary, fontSize: 18)),
                      Text(' /day',
                          style: AppTextStyles.caption
                              .copyWith(color: c.textSecondary)),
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

// ──────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.construction_rounded,
              size: 64, color: c.textSecondary),
          AppSpacing.gapMd,
          Text(
            context.t('noRentalsAvailable'),
            textAlign: TextAlign.center,
            style: AppTextStyles.h3.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            context.t('tryAnotherCategory'),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium
                .copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}
