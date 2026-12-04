import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/providers.dart';
import '../../core/app/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import 'add_address_screen.dart';
import 'data/address_model.dart';

/// Lists the user's saved delivery addresses; opens AddAddressScreen for new ones.
class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final addressesAsync = ref.watch(myAddressesProvider);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: c.textPrimary),
        title: Text(
          context.t('myAddresses'),
          style: AppTextStyles.h3.copyWith(color: c.textPrimary),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myAddressesProvider);
          await ref.read(myAddressesProvider.future);
        },
        child: addressesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Text('$e',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium.copyWith(color: c.error)),
            ),
          ),
          data: (list) {
            if (list.isEmpty) return const _Empty();
            return ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: list.length,
              separatorBuilder: (_, __) => AppSpacing.gapMd,
              itemBuilder: (_, i) => _AddressCard(
                address: list[i],
                onSetDefault: list[i].isDefault
                    ? null
                    : () => _setDefault(context, ref, list[i].id),
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddAddress(context, ref),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: Text(context.t('addAddress')),
      ),
    );
  }

  Future<void> _openAddAddress(BuildContext context, WidgetRef ref) async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddAddressScreen()),
    );
    if (created == true) ref.invalidate(myAddressesProvider);
  }

  Future<void> _setDefault(
    BuildContext context,
    WidgetRef ref,
    String id,
  ) async {
    try {
      await ref.read(addressRepoProvider).setDefault(id);
      ref.invalidate(myAddressesProvider);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    }
  }
}

// ──────────────────────────────────────────────────────────────────────
// Address card
// ──────────────────────────────────────────────────────────────────────

class _AddressCard extends StatelessWidget {
  final AddressModel address;
  final VoidCallback? onSetDefault;
  const _AddressCard({required this.address, this.onSetDefault});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: address.isDefault ? c.primary : c.border,
          width: address.isDefault ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: c.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.location_on_rounded,
                    color: c.primary, size: 20),
              ),
              AppSpacing.wMd,
              Expanded(
                child: Text(
                  address.label,
                  style: AppTextStyles.h4.copyWith(color: c.textPrimary),
                ),
              ),
              if (address.isDefault)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: c.primarySoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    context.t('defaultAddress').toUpperCase(),
                    style: AppTextStyles.caption.copyWith(
                      color: c.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 10,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
            ],
          ),
          AppSpacing.gapSm,
          Text(
            address.oneLine,
            style: AppTextStyles.bodyMedium.copyWith(color: c.textSecondary),
          ),
          if (address.landmark?.isNotEmpty == true) ...[
            const SizedBox(height: 4),
            Text(
              '📍 ${address.landmark}',
              style: AppTextStyles.bodySmall
                  .copyWith(color: c.textSecondary),
            ),
          ],
          if (onSetDefault != null) ...[
            AppSpacing.gapMd,
            TextButton.icon(
              onPressed: onSetDefault,
              icon: const Icon(Icons.star_outline_rounded, size: 18),
              label: Text(context.t('setDefault')),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// Empty state
// ──────────────────────────────────────────────────────────────────────

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.15),
        Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: c.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.location_off_outlined,
                color: c.primary, size: 48),
          ),
        ),
        AppSpacing.gapLg,
        Center(
          child: Text(
            context.t('addressesEmpty'),
            style: AppTextStyles.h2.copyWith(color: c.textPrimary),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48),
          child: Text(
            context.t('addressesEmptyBody'),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(color: c.textSecondary),
          ),
        ),
      ],
    );
  }
}
