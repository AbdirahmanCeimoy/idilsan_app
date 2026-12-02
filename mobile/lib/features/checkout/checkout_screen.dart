import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/pill_tag.dart';
import '../../core/widgets/primary_gradient_button.dart';
import '../addresses/data/address_model.dart';
import '../cart/cart_controller.dart';
import '../cart/data/cart_model.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  int _paymentIdx = 0;
  String? _selectedAddressId;
  bool _submitting = false;

  final _methods = const [
    _Method(
      name: 'Hormuud EVC Plus',
      subtitle: 'Push USSD prompt to *712#',
      badge: 'POPULAR & INSTANT',
      badgeColor: _BadgeColor.orange,
      initials: 'EVC',
      brandColor: Color(0xFF17A74A),
      apiValue: 'hormuud',
    ),
    _Method(
      name: 'Dahabshiil eDahab',
      subtitle: 'Direct gateway push *789# payment',
      badge: 'FAST PAY',
      badgeColor: _BadgeColor.cyan,
      initials: 'eD',
      brandColor: Color(0xFF1E62B4),
      apiValue: 'bank',
    ),
    _Method(
      name: 'Cash on Delivery',
      subtitle: 'Pay when the driver drops off at site',
      initials: '\$',
      brandColor: Color(0xFFCFDAE4),
      apiValue: 'cash',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartControllerProvider).cart;
    final addressesAsync = ref.watch(myAddressesProvider);

    // Default-select the default address once loaded.
    addressesAsync.whenData((list) {
      if (_selectedAddressId == null && list.isNotEmpty) {
        final def = list.firstWhere(
          (a) => a.isDefault,
          orElse: () => list.first,
        );
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _selectedAddressId = def.id);
        });
      }
    });

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TopBar(onBack: () => Navigator.pop(context)),
                    AppSpacing.gapSm,
                    const Padding(
                      padding: AppSpacing.screenPadding,
                      child: _StatusBadges(),
                    ),
                    AppSpacing.gapLg,
                    Padding(
                      padding: AppSpacing.screenPadding,
                      child: _AddressCard(
                        addressesAsync: addressesAsync,
                        selectedId: _selectedAddressId,
                        onPick: (id) =>
                            setState(() => _selectedAddressId = id),
                      ),
                    ),
                    AppSpacing.gapLg,
                    Padding(
                      padding: AppSpacing.screenPadding,
                      child: _OrderManifest(cart: cart),
                    ),
                    AppSpacing.gapLg,
                    Padding(
                      padding: AppSpacing.screenPadding,
                      child: _PaymentMethods(
                        methods: _methods,
                        selected: _paymentIdx,
                        onSelect: (i) => setState(() => _paymentIdx = i),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _ConfirmBar(
              method: _methods[_paymentIdx],
              cart: cart,
              enabled: _selectedAddressId != null &&
                  cart.hasProducts &&
                  !_submitting,
              submitting: _submitting,
              onConfirm: _placeOrder,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _placeOrder() async {
    final cart = ref.read(cartControllerProvider).cart;
    if (_selectedAddressId == null) return;
    if (!cart.hasProducts) {
      _snack('Cart has no products to check out');
      return;
    }
    setState(() => _submitting = true);
    try {
      final orders = await ref.read(orderRepoProvider).checkout(
            deliveryAddressId: _selectedAddressId!,
            paymentMethod: _methods[_paymentIdx].apiValue,
          );
      await ref.read(cartControllerProvider.notifier).refresh();
      if (!mounted) return;
      _showSuccess(orders);
    } catch (e) {
      _snack('Checkout failed: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.error),
    );
  }

  void _showSuccess(List<Map<String, dynamic>> orders) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle_rounded,
            color: AppColors.success, size: 48),
        title: const Text('Order placed'),
        content: Text(
          '${orders.length} order${orders.length == 1 ? '' : 's'} created. '
          'Order ${orders.first['order_number']} total '
          '\$${orders.first['total']}.',
          textAlign: TextAlign.center,
        ),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context); // back to cart / home
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// TOP BAR
// ============================================================
class _TopBar extends StatelessWidget {
  final VoidCallback onBack;
  const _TopBar({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.sm),
      child: Row(
        children: [
          Material(
            color: AppColors.surface,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onBack,
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(Icons.arrow_back),
              ),
            ),
          ),
          AppSpacing.wMd,
          Expanded(
            child: Text('Site Delivery Checkout', style: AppTextStyles.h3),
          ),
        ],
      ),
    );
  }
}

class _StatusBadges extends StatelessWidget {
  const _StatusBadges();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          '256-BIT ESCROW VAULT',
          style: AppTextStyles.caption.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
        const Spacer(),
        Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: AppColors.success,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            'Live Mogadishu Gateway',
            style: AppTextStyles.bodySmall.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// ADDRESS CARD — picker from /api/addresses
// ============================================================
class _AddressCard extends StatelessWidget {
  final AsyncValue<List<AddressModel>> addressesAsync;
  final String? selectedId;
  final ValueChanged<String> onPick;

  const _AddressCard({
    required this.addressesAsync,
    required this.selectedId,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.location_on_rounded,
                    color: AppColors.primary, size: 20),
              ),
              AppSpacing.wMd,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Site Delivery Point', style: AppTextStyles.h4),
                    Text('Pick where your materials should land',
                        style: AppTextStyles.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          AppSpacing.gapMd,
          addressesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Could not load: $e',
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.error)),
            data: (list) {
              if (list.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.info_outline, color: AppColors.primary),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'No addresses yet — add one from Profile before checking out.',
                        ),
                      ),
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  for (final a in list)
                    _AddressRow(
                      address: a,
                      selected: a.id == selectedId,
                      onTap: () => onPick(a.id),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _AddressRow extends StatelessWidget {
  final AddressModel address;
  final bool selected;
  final VoidCallback onTap;

  const _AddressRow({
    required this.address,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : AppColors.background,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(address.label, style: AppTextStyles.labelLarge),
                      if (address.isDefault) ...[
                        const SizedBox(width: 8),
                        PillTag.blue('DEFAULT'),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(address.oneLine, style: AppTextStyles.bodySmall),
                ],
              ),
            ),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.border,
                  width: 2,
                ),
                color: selected ? AppColors.primary : Colors.transparent,
              ),
              child: selected
                  ? const Icon(Icons.check, color: Colors.white, size: 14)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ORDER MANIFEST (from real cart)
// ============================================================
class _OrderManifest extends StatelessWidget {
  final CartView cart;
  const _OrderManifest({required this.cart});

  @override
  Widget build(BuildContext context) {
    final productCount =
        cart.shops.fold<int>(0, (n, g) => n + g.items.where((i) => !i.isRental).length);
    final rentalCount =
        cart.shops.fold<int>(0, (n, g) => n + g.items.where((i) => i.isRental).length);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.description_outlined,
                    color: AppColors.primary, size: 20),
              ),
              AppSpacing.wMd,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Order Manifest', style: AppTextStyles.h4),
                    Text(
                      '$productCount product${productCount == 1 ? '' : 's'} · '
                      '$rentalCount equipment hire${rentalCount == 1 ? '' : 's'}',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          AppSpacing.gapMd,
          for (final g in cart.shops)
            ...g.items.map((it) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _row(it),
                )),
          AppSpacing.gapSm,
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Column(
              children: [
                _totalLine('Subtotal', cart.grandSubtotal),
                if (cart.grandDeposit > 0) ...[
                  const SizedBox(height: 6),
                  _totalLine(
                      'Deposit (refundable)', cart.grandDeposit),
                ],
                const Divider(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text('TOTAL PAYABLE',
                          style: AppTextStyles.caption.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                            letterSpacing: 0.6,
                          )),
                    ),
                    Text('\$${cart.grandTotal.toStringAsFixed(2)}',
                        style: AppTextStyles.h1.copyWith(
                          color: AppColors.primary,
                          fontSize: 24,
                        )),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(CartItemView it) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              it.isRental
                  ? Icons.agriculture_outlined
                  : Icons.inventory_2_outlined,
              color: it.isRental ? AppColors.accent : AppColors.primary,
            ),
          ),
          AppSpacing.wMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(it.name,
                          style: AppTextStyles.labelLarge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ),
                    if (it.isRental) PillTag.orange('RENTAL'),
                  ],
                ),
                Text(
                  it.isRental
                      ? '${it.days} days · \$${it.dailyRate?.toStringAsFixed(2)}/day'
                      : 'Qty ${it.quantity} · \$${it.price?.toStringAsFixed(2)}/${it.unit}',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
          Text('\$${it.subtotal.toStringAsFixed(2)}',
              style: AppTextStyles.h4.copyWith(fontSize: 15)),
        ],
      ),
    );
  }

  Widget _totalLine(String label, double value) => Row(
        children: [
          Expanded(child: Text(label, style: AppTextStyles.bodyMedium)),
          Text('\$${value.toStringAsFixed(2)}',
              style: AppTextStyles.labelLarge),
        ],
      );
}

// ============================================================
// PAYMENT METHODS
// ============================================================
enum _BadgeColor { orange, cyan }

class _Method {
  final String name;
  final String subtitle;
  final String? badge;
  final _BadgeColor? badgeColor;
  final String initials;
  final Color brandColor;
  final String apiValue;
  const _Method({
    required this.name,
    required this.subtitle,
    this.badge,
    this.badgeColor,
    required this.initials,
    required this.brandColor,
    required this.apiValue,
  });
}

class _PaymentMethods extends StatelessWidget {
  final List<_Method> methods;
  final int selected;
  final ValueChanged<int> onSelect;

  const _PaymentMethods({
    required this.methods,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.account_balance_wallet_outlined,
                    color: AppColors.primary, size: 20),
              ),
              AppSpacing.wMd,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Somali Mobile Money & Banks',
                        style: AppTextStyles.h4),
                    Text('Instant USSD clearance',
                        style: AppTextStyles.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          AppSpacing.gapMd,
          for (int i = 0; i < methods.length; i++) ...[
            _MethodRow(
              method: methods[i],
              selected: i == selected,
              onTap: () => onSelect(i),
            ),
            if (i < methods.length - 1) AppSpacing.gapSm,
          ],
        ],
      ),
    );
  }
}

class _MethodRow extends StatelessWidget {
  final _Method method;
  final bool selected;
  final VoidCallback onTap;

  const _MethodRow({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : AppColors.background,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: method.brandColor,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Text(
                method.initials,
                style: AppTextStyles.labelLarge.copyWith(
                  color: Colors.white,
                  fontSize: 13,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            AppSpacing.wMd,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(method.name,
                            style: AppTextStyles.labelLarge),
                      ),
                      if (method.badge != null) ...[
                        const SizedBox(width: 8),
                        _BadgeChip(
                          label: method.badge!,
                          color: method.badgeColor ?? _BadgeColor.orange,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(method.subtitle, style: AppTextStyles.bodySmall),
                ],
              ),
            ),
            AppSpacing.wSm,
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.border,
                  width: 2,
                ),
                color: selected ? AppColors.primary : Colors.transparent,
              ),
              child: selected
                  ? const Icon(Icons.check, color: Colors.white, size: 14)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  final String label;
  final _BadgeColor color;
  const _BadgeChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final bg = color == _BadgeColor.orange
        ? const Color(0xFFFFEBDB)
        : const Color(0xFFDBF1FB);
    final fg = color == _BadgeColor.orange
        ? AppColors.accent
        : const Color(0xFF1F7FA8);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
          fontSize: 10,
        ),
      ),
    );
  }
}

// ============================================================
// CONFIRM BAR
// ============================================================
class _ConfirmBar extends StatelessWidget {
  final _Method method;
  final CartView cart;
  final bool enabled;
  final bool submitting;
  final VoidCallback onConfirm;

  const _ConfirmBar({
    required this.method,
    required this.cart,
    required this.enabled,
    required this.submitting,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: Color(0x0F202A35),
            blurRadius: 24,
            offset: Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Opacity(
              opacity: enabled ? 1 : 0.5,
              child: PrimaryGradientButton(
                label: submitting
                    ? 'Placing order…'
                    : 'Confirm & Pay via ${method.name.split(' ').first} '
                        '(\$${cart.grandTotal.toStringAsFixed(2)})',
                icon: Icons.lock_outline,
                onPressed: enabled ? onConfirm : null,
                expand: true,
                height: 56,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.verified_user_outlined,
                    size: 14, color: AppColors.success),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    'Protected by Central Bank of Somalia Compliant Gateway',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
