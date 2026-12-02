import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/app/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import '../../core/widgets/pill_tag.dart';
import '../../core/widgets/primary_gradient_button.dart';
import '../auth/auth_controller.dart';
import '../auth/login_screen.dart';
import '../checkout/checkout_screen.dart';
import 'cart_controller.dart';
import 'data/cart_model.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(authControllerProvider).isLoggedIn) {
        ref.read(cartControllerProvider.notifier).refresh();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final cartState = ref.watch(cartControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text(context.t('yourCart')),
            const SizedBox(width: 8),
            if (cartState.itemCount > 0)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${cartState.itemCount}',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (cartState.cart.itemCount > 0)
            TextButton(
              onPressed: () =>
                  ref.read(cartControllerProvider.notifier).clear(),
              child: Text(
                context.t('clear'),
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: !auth.isLoggedIn
          ? _GuestEmpty(onSignIn: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            ))
          : cartState.loading && cartState.cart.itemCount == 0
              ? const Center(child: CircularProgressIndicator())
              : cartState.cart.itemCount == 0
                  ? const _EmptyCart()
                  : _CartBody(cart: cartState.cart),
      bottomNavigationBar: cartState.cart.itemCount > 0 && auth.isLoggedIn
          ? _CheckoutBar(cart: cartState.cart)
          : null,
    );
  }
}

class _CartBody extends ConsumerWidget {
  final CartView cart;
  const _CartBody({required this.cart});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () =>
          ref.read(cartControllerProvider.notifier).refresh(),
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          for (final group in cart.shops) ...[
            _ShopGroup(group: group),
            AppSpacing.gapLg,
          ],
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            child: Column(
              children: [
                _totalRow(context.t('subtotal'), cart.grandSubtotal),
                if (cart.grandDeposit > 0) ...[
                  AppSpacing.gapSm,
                  _totalRow(context.t('rentalDeposit'), cart.grandDeposit),
                ],
                const Divider(height: 24),
                _totalRow(context.t('total'), cart.grandTotal, bold: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _totalRow(String label, double value, {bool bold = false}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: bold
                ? AppTextStyles.h4.copyWith(fontSize: 16)
                : AppTextStyles.bodyMedium,
          ),
        ),
        Text(
          '\$${value.toStringAsFixed(2)}',
          style: bold
              ? AppTextStyles.h3
                  .copyWith(color: AppColors.primary, fontSize: 22)
              : AppTextStyles.labelLarge,
        ),
      ],
    );
  }
}

class _ShopGroup extends StatelessWidget {
  final CartGroupView group;
  const _ShopGroup({required this.group});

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
              const Icon(Icons.store_outlined,
                  size: 18, color: AppColors.primary),
              const SizedBox(width: 6),
              Expanded(child: Text(group.shopName, style: AppTextStyles.h4)),
              Text(
                '\$${group.shopSubtotal.toStringAsFixed(2)}',
                style: AppTextStyles.labelLarge
                    .copyWith(color: AppColors.primary),
              ),
            ],
          ),
          AppSpacing.gapMd,
          for (int i = 0; i < group.items.length; i++) ...[
            _ItemRow(item: group.items[i]),
            if (i < group.items.length - 1) ...[
              AppSpacing.gapSm,
              const Divider(height: 1, color: AppColors.border),
              AppSpacing.gapSm,
            ],
          ],
        ],
      ),
    );
  }
}

class _ItemRow extends ConsumerWidget {
  final CartItemView item;
  const _ItemRow({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            item.isRental
                ? Icons.precision_manufacturing_outlined
                : Icons.inventory_2_outlined,
            color: AppColors.primary,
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
                    child: Text(
                      item.name,
                      style: AppTextStyles.labelLarge,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (item.isRental) PillTag.orange('RENTAL'),
                ],
              ),
              const SizedBox(height: 2),
              if (item.isRental)
                Text(
                  '\$${item.dailyRate?.toStringAsFixed(2)}/day · ${item.days} days',
                  style: AppTextStyles.bodySmall,
                )
              else
                Text(
                  '\$${item.price?.toStringAsFixed(2)} / ${item.unit}',
                  style: AppTextStyles.bodySmall,
                ),
              AppSpacing.gapSm,
              Row(
                children: [
                  _QtyStepper(item: item),
                  const Spacer(),
                  Text(
                    '\$${item.subtotal.toStringAsFixed(2)}',
                    style: AppTextStyles.h4.copyWith(fontSize: 16),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: () => ref
                        .read(cartControllerProvider.notifier)
                        .removeItem(item.cartItemId),
                    borderRadius: BorderRadius.circular(999),
                    child: const Padding(
                      padding: EdgeInsets.all(6),
                      child: Icon(Icons.delete_outline,
                          size: 20, color: AppColors.error),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QtyStepper extends ConsumerWidget {
  final CartItemView item;
  const _QtyStepper({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          _stepBtn(Icons.remove, () {
            if (item.quantity > 1) {
              ref.read(cartControllerProvider.notifier).updateItem(
                    item.cartItemId,
                    quantity: item.quantity - 1,
                  );
            }
          }),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              '${item.quantity}',
              style: AppTextStyles.labelLarge.copyWith(fontSize: 14),
            ),
          ),
          _stepBtn(Icons.add, () {
            ref.read(cartControllerProvider.notifier).updateItem(
                  item.cartItemId,
                  quantity: item.quantity + 1,
                );
          }),
        ],
      ),
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: 22,
          height: 22,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 14, color: AppColors.primary),
        ),
      );
}

class _CheckoutBar extends StatelessWidget {
  final CartView cart;
  const _CheckoutBar({required this.cart});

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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: SafeArea(
        top: false,
        child: PrimaryGradientButton(
          label:
              '${context.t('checkout')} · \$${cart.grandTotal.toStringAsFixed(2)}',
          icon: Icons.lock_outline,
          expand: true,
          height: 56,
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CheckoutScreen()),
          ),
        ),
      ),
    );
  }
}

class _GuestEmpty extends StatelessWidget {
  final VoidCallback onSignIn;
  const _GuestEmpty({required this.onSignIn});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.lock_outline,
                size: 48, color: AppColors.primary),
          ),
          AppSpacing.gapLg,
          Text(context.t('guestCartTitle'), style: AppTextStyles.h2),
          const SizedBox(height: 6),
          Text(
            context.t('guestCartSubtitle'),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium
                .copyWith(color: AppColors.textSecondary),
          ),
          AppSpacing.gapXl,
          PrimaryGradientButton(
            label: context.t('signIn'),
            icon: Icons.login_rounded,
            onPressed: onSignIn,
            expand: true,
          ),
        ],
      ),
    );
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.shopping_cart_outlined,
                size: 48, color: AppColors.primary),
          ),
          AppSpacing.gapLg,
          Text(context.t('emptyCartTitle'), style: AppTextStyles.h2),
          const SizedBox(height: 6),
          Text(
            context.t('emptyCartSubtitle'),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium
                .copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
