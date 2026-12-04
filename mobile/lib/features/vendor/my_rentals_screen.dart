import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/providers.dart';
import '../../core/app/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import '../catalog/data/rental_item_model.dart';
import 'add_rental_screen.dart';

/// Vendor-only list of their own rental items with quick actions:
///   - Edit (push AddRentalScreen with the row pre-filled)
///   - Toggle active / inactive
///   - Delete (confirmation dialog)
class MyRentalsScreen extends ConsumerWidget {
  const MyRentalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final async = ref.watch(myRentalsProvider);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: c.textPrimary),
        title: Text(
          context.t('myRentals'),
          style: AppTextStyles.h3.copyWith(color: c.textPrimary),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: c.primary,
        foregroundColor: Colors.white,
        onPressed: () async {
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
        icon: const Icon(Icons.add),
        label: Text(context.t('addRental')),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myRentalsProvider);
          await ref.read(myRentalsProvider.future);
        },
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('$e',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium
                      .copyWith(color: c.textSecondary)),
            ),
          ),
          data: (items) => items.isEmpty
              ? _EmptyState()
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                      100),
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => AppSpacing.gapSm,
                  itemBuilder: (_, i) => _RentalRow(item: items[i]),
                ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────

class _RentalRow extends ConsumerWidget {
  final RentalItemModel item;
  const _RentalRow({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final isAvailable = item.quantity > 0;
    return Container(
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
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: c.primarySoft,
                  borderRadius: BorderRadius.circular(12),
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
                    ? Icon(Icons.construction_rounded, color: c.primary)
                    : null,
              ),
              AppSpacing.wMd,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name,
                        style: AppTextStyles.labelLarge
                            .copyWith(color: c.textPrimary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text('\$${item.dailyRate.toStringAsFixed(2)}',
                            style: AppTextStyles.h4.copyWith(
                                color: c.primary, fontSize: 15)),
                        Text(' /day',
                            style: AppTextStyles.bodySmall
                                .copyWith(color: c.textSecondary)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Qty ${item.quantity}  ·  '
                      '${item.condition.toUpperCase()}  ·  '
                      'Dep \$${item.deposit.toStringAsFixed(0)}',
                      style: AppTextStyles.caption
                          .copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          AppSpacing.gapSm,
          Row(
            children: [
              _ActionChip(
                icon: Icons.edit_outlined,
                label: context.t('edit'),
                onTap: () async {
                  final saved = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AddRentalScreen(item: item),
                    ),
                  );
                  if (saved == true) {
                    ref.invalidate(myRentalsProvider);
                    ref.invalidate(rentalItemsProvider);
                  }
                },
              ),
              const SizedBox(width: 8),
              _ActionChip(
                icon: isAvailable
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                label: isAvailable
                    ? context.t('markUnavailable')
                    : context.t('markAvailable'),
                onTap: () async {
                  try {
                    await ref.read(catalogRepoProvider).updateRentalItem(
                          item.id,
                          quantity: isAvailable ? 0 : 1,
                        );
                    ref.invalidate(myRentalsProvider);
                    ref.invalidate(rentalItemsProvider);
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('$e')),
                    );
                  }
                },
              ),
              const Spacer(),
              _ActionChip(
                icon: Icons.delete_outline,
                label: context.t('delete'),
                destructive: true,
                onTap: () => _confirmDelete(context, ref),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.t('deleteRental')),
        content: Text(
            '${context.t('deleteRentalConfirm')}\n\n"${item.name}"'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.t('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.t('delete')),
          ),
        ],
      ),
    );
    if (go != true) return;
    try {
      await ref.read(catalogRepoProvider).deleteRentalItem(item.id);
      ref.invalidate(myRentalsProvider);
      ref.invalidate(rentalItemsProvider);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${item.name} deleted')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    }
  }
}

// ──────────────────────────────────────────────────────────────

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = destructive ? c.error : c.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: destructive ? c.errorSoft : c.primarySoft,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTextStyles.caption.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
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
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 32),
      children: [
        Icon(Icons.construction_rounded,
            size: 72, color: c.textSecondary),
        AppSpacing.gapLg,
        Text(
          context.t('noRentalsYet'),
          textAlign: TextAlign.center,
          style: AppTextStyles.h3.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: 6),
        Text(
          context.t('noRentalsYetHint'),
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMedium.copyWith(color: c.textSecondary),
        ),
      ],
    );
  }
}
