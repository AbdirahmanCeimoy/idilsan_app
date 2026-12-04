import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/providers.dart';
import '../../core/app/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import '../catalog/data/category_model.dart';
import 'browse_screen.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final materialsAsync = ref.watch(categoriesProvider('material'));
    final rentalsAsync = ref.watch(categoriesProvider('rental'));

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: c.textPrimary),
        title: Text(
          context.t('constructionCategories'),
          style: AppTextStyles.h3.copyWith(color: c.textPrimary),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(categoriesProvider),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            _SectionTitle(
              icon: Icons.foundation_outlined,
              label: context.t('materialsCategoriesLabel'),
            ),
            AppSpacing.gapMd,
            _CategoryGrid(
              async: materialsAsync,
              mode: BrowseMode.products,
            ),
            AppSpacing.gapXl,
            _SectionTitle(
              icon: Icons.construction_outlined,
              label: context.t('rentalCategoriesLabel'),
            ),
            AppSpacing.gapMd,
            _CategoryGrid(
              async: rentalsAsync,
              mode: BrowseMode.rentals,
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String label;
  const _SectionTitle({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Icon(icon, size: 20, color: c.primary),
        const SizedBox(width: 8),
        Text(label, style: AppTextStyles.h3.copyWith(color: c.textPrimary)),
      ],
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  final AsyncValue<List<CategoryModel>> async;
  final BrowseMode mode;

  const _CategoryGrid({required this.async, required this.mode});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return async.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (e, _) => Text(
        '$e',
        style: AppTextStyles.bodySmall.copyWith(color: c.error),
      ),
      data: (cats) => cats.isEmpty
          ? Text(
              context.t('noCategories'),
              style: AppTextStyles.bodyMedium
                  .copyWith(color: c.textSecondary),
            )
          : GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.9,
              ),
              itemCount: cats.length,
              itemBuilder: (_, i) => _CategoryTile(category: cats[i], mode: mode),
            ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final CategoryModel category;
  final BrowseMode mode;
  const _CategoryTile({required this.category, required this.mode});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BrowseScreen(
            title: category.name,
            mode: mode,
            categoryId: mode == BrowseMode.products ? category.id : null,
          ),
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
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: c.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child:
                  Icon(_iconFor(category.slug), color: c.primary, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              category.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(String slug) {
    switch (slug) {
      case 'cement':
        return Icons.inbox_outlined;
      case 'steel':
        return Icons.linear_scale_rounded;
      case 'blocks':
        return Icons.grid_view_rounded;
      case 'tiles':
        return Icons.view_module_outlined;
      case 'pipes':
        return Icons.timeline_rounded;
      case 'electrical':
        return Icons.bolt_outlined;
      case 'paint':
        return Icons.brush_outlined;
      case 'sand':
      case 'aggregate':
        return Icons.waves_outlined;
      case 'generators':
        return Icons.power_outlined;
      case 'mixers':
        return Icons.precision_manufacturing_outlined;
      case 'scaffolding':
        return Icons.stacked_bar_chart_rounded;
      default:
        return Icons.category_outlined;
    }
  }
}
