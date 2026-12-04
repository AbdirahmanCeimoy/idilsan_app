import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/providers.dart';
import '../../core/app/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/pill_tag.dart';
import '../../core/widgets/primary_gradient_button.dart';
import '../auth/auth_controller.dart';
import '../auth/login_screen.dart';
import '../cart/cart_controller.dart';
import '../catalog/data/product_model.dart';
import '../catalog/data/rental_item_model.dart';
import '../checkout/checkout_screen.dart';
import '../rentals/rental_booking_screen.dart';
import '../reviews/widgets/reviews_section.dart';
import '../shops/shop_profile_screen.dart';
import '../wishlist/wishlist_controller.dart';

/// Accepts either a [product] OR a [rental]. Exactly one must be non-null.
class EquipmentDetailsScreen extends ConsumerStatefulWidget {
  final ProductModel? product;
  final RentalItemModel? rental;
  const EquipmentDetailsScreen({super.key, this.product, this.rental})
      : assert(product != null || rental != null,
            'Pass either product or rental');

  @override
  ConsumerState<EquipmentDetailsScreen> createState() =>
      _EquipmentDetailsScreenState();
}

class _EquipmentDetailsScreenState
    extends ConsumerState<EquipmentDetailsScreen> {
  int _tab = 0;
  final _tabs = const ['Specifications', 'Requirements', 'Logistics'];

  bool get _isRental => widget.rental != null;
  ProductModel? get _p => widget.product;
  RentalItemModel? get _r => widget.rental;

  @override
  Widget build(BuildContext context) {
    final name = _isRental ? _r!.name : _p!.name;
    final rating = _isRental ? _r!.rating : _p!.rating;
    final reviews = _isRental ? 0 : _p!.totalReviews;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 100),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TopBar(
                      onBack: () => Navigator.pop(context),
                      title: _isRental ? 'Equipment Details' : 'Product Details',
                      isRental: _isRental,
                      itemId: _isRental ? _r!.id : _p!.id,
                      itemName: _isRental ? _r!.name : _p!.name,
                    ),
                    AppSpacing.gapMd,
                    Padding(
                      padding: AppSpacing.screenPadding,
                      child: _HeroCarousel(
                        images: _isRental ? _r!.images : _p!.images,
                        rental: _isRental,
                      ),
                    ),
                    AppSpacing.gapLg,
                    Padding(
                      padding: AppSpacing.screenPadding,
                      child: _InfoCard(
                        name: name,
                        rating: rating,
                        reviews: reviews,
                        product: _p,
                        rental: _r,
                      ),
                    ),
                    AppSpacing.gapLg,
                    Padding(
                      padding: AppSpacing.screenPadding,
                      child: _VisitShopStrip(
                        shopId: _isRental ? _r!.shopId : _p!.shopId,
                      ),
                    ),
                    AppSpacing.gapLg,
                    Padding(
                      padding: AppSpacing.screenPadding,
                      child: _TabsSegment(
                        tabs: _tabs,
                        selected: _tab,
                        onChange: (i) => setState(() => _tab = i),
                      ),
                    ),
                    AppSpacing.gapLg,
                    Padding(
                      padding: AppSpacing.screenPadding,
                      child: _TabContent(
                        tab: _tab,
                        product: _p,
                        rental: _r,
                      ),
                    ),
                    AppSpacing.gapLg,
                    if (_isRental) ...[
                      Padding(
                        padding: AppSpacing.screenPadding,
                        child: _RentalRules(rental: _r!),
                      ),
                      AppSpacing.gapLg,
                    ],
                    Padding(
                      padding: AppSpacing.screenPadding,
                      child: ReviewsSection(
                        productId: _isRental ? null : _p!.id,
                        rentalItemId: _isRental ? _r!.id : null,
                        aggregateRating:
                            _isRental ? _r!.rating : _p!.rating,
                        totalReviews:
                            _isRental ? 0 : _p!.totalReviews,
                      ),
                    ),
                    AppSpacing.gapLg,
                  ],
                ),
              ),
            ),
            _BottomBar(
              isRental: _isRental,
              price: _isRental ? _r!.dailyRate : (_p?.price ?? 0),
              unit: _isRental ? '/day' : '/${_p?.unit}',
              onPrimary: _onPrimary,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onPrimary() async {
    final auth = ref.read(authControllerProvider);
    if (!auth.isLoggedIn) {
      final ok = await _promptLogin();
      if (!ok || !mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      if (!mounted || !ref.read(authControllerProvider).isLoggedIn) return;
    }

    // Rentals: hand off to the dedicated booking screen
    // (date picker + cost breakdown + confirm).
    if (_isRental) {
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RentalBookingScreen(rental: _r!),
        ),
      );
      return;
    }

    try {
      await ref
          .read(cartControllerProvider.notifier)
          .addProduct(_p!.id, _p!.minOrder);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${_p!.name} added to cart',
          ),
          action: SnackBarAction(
            label: 'Checkout',
            textColor: Colors.white,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CheckoutScreen()),
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not add: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<bool> _promptLogin() async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign in required'),
        content: const Text('Please sign in to add items to the cart.'),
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
// TOP BAR
// ============================================================
class _TopBar extends ConsumerWidget {
  final VoidCallback onBack;
  final String title;
  final bool isRental;
  final String itemId;
  final String itemName;

  const _TopBar({
    required this.onBack,
    required this.title,
    required this.isRental,
    required this.itemId,
    required this.itemName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishlist = ref.watch(wishlistControllerProvider);
    final saved =
        isRental ? wishlist.hasRental(itemId) : wishlist.hasProduct(itemId);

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
          Expanded(child: Text(title, style: AppTextStyles.h3)),
          Material(
            color: saved ? AppColors.primaryLight : AppColors.surface,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () async {
                final ctrl = ref.read(wishlistControllerProvider.notifier);
                if (isRental) {
                  await ctrl.toggleRental(itemId);
                } else {
                  await ctrl.toggleProduct(itemId);
                }
                if (!context.mounted) return;
                final nowSaved = isRental
                    ? ref.read(wishlistControllerProvider).hasRental(itemId)
                    : ref.read(wishlistControllerProvider).hasProduct(itemId);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(nowSaved
                        ? '$itemName ${context.t('savedToWishlist')}'
                        : '$itemName ${context.t('removedFromWishlist')}'),
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  saved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: saved ? AppColors.primary : AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// HERO CAROUSEL (PageView + dots)
// ============================================================
class _HeroCarousel extends StatefulWidget {
  final List<String> images;
  final bool rental;
  const _HeroCarousel({required this.images, this.rental = false});

  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  final _ctrl = PageController();
  int _idx = 0;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  BoxDecoration _placeholder() => BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        gradient: LinearGradient(
          colors: widget.rental
              ? const [Color(0xFFB4894F), Color(0xFF7A5922)]
              : const [Color(0xFF59C8F4), Color(0xFF168CF5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      );

  Widget _fallbackIcon() => Center(
        child: Icon(
          widget.rental
              ? Icons.agriculture_rounded
              : Icons.inventory_2_outlined,
          color: Colors.white,
          size: 110,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final imgs = widget.images;
    final count = imgs.isEmpty ? 1 : imgs.length;

    return Stack(
      children: [
        SizedBox(
          height: 240,
          width: double.infinity,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            child: PageView.builder(
              controller: _ctrl,
              itemCount: count,
              onPageChanged: (i) => setState(() => _idx = i),
              itemBuilder: (_, i) {
                if (imgs.isEmpty) {
                  return Container(
                    decoration: _placeholder(),
                    child: _fallbackIcon(),
                  );
                }
                return Container(
                  decoration: _placeholder().copyWith(
                    image: DecorationImage(
                      image: NetworkImage(imgs[i]),
                      fit: BoxFit.cover,
                      onError: (_, __) {},
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        if (count > 1)
          Positioned(
            left: 0,
            right: 0,
            bottom: 12,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 0; i < count; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _idx ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _idx
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
              ],
            ),
          ),
        if (count > 1)
          Positioned(
            top: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${_idx + 1} / $count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ============================================================
// INFO CARD (price + tags)
// ============================================================
class _InfoCard extends StatelessWidget {
  final String name;
  final double rating;
  final int reviews;
  final ProductModel? product;
  final RentalItemModel? rental;

  const _InfoCard({
    required this.name,
    required this.rating,
    required this.reviews,
    this.product,
    this.rental,
  });

  @override
  Widget build(BuildContext context) {
    final isRental = rental != null;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (isRental)
                PillTag.solidOrange('HEAVY EQUIPMENT')
              else
                PillTag.orange(product!.condition.toUpperCase()),
              const SizedBox(width: 8),
              if (isRental)
                PillTag.cyan('Qty ${rental!.quantity}')
              else
                PillTag.cyan('Stock ${product!.stock}'),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded,
                        size: 16, color: AppColors.accent),
                    const SizedBox(width: 4),
                    Text(rating.toStringAsFixed(2),
                        style: AppTextStyles.bodyMedium
                            .copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(width: 2),
                    Text('($reviews)', style: AppTextStyles.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          AppSpacing.gapMd,
          Text(name, style: AppTextStyles.h2.copyWith(fontSize: 22)),
          const SizedBox(height: 4),
          Text(
            isRental
                ? 'Condition: ${rental!.condition}'
                : (product!.description ?? 'No description'),
            style: AppTextStyles.bodySmall,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          AppSpacing.gapMd,
          const Divider(height: 1, color: AppColors.border),
          AppSpacing.gapMd,
          if (isRental) ...[
            _priceRow('\$${rental!.dailyRate.toStringAsFixed(2)}', '/day'),
            if (rental!.weeklyRate != null) ...[
              AppSpacing.gapSm,
              _subRow('Weekly',
                  '\$${rental!.weeklyRate!.toStringAsFixed(2)}'),
            ],
            if (rental!.monthlyRate != null) ...[
              AppSpacing.gapSm,
              _subRow('Monthly',
                  '\$${rental!.monthlyRate!.toStringAsFixed(2)}'),
            ],
            if (rental!.deposit > 0) ...[
              AppSpacing.gapSm,
              _subRow('Deposit (refundable)',
                  '\$${rental!.deposit.toStringAsFixed(2)}'),
            ],
            if (rental!.requiresOperator) ...[
              AppSpacing.gapSm,
              _subRow(
                'Operator required',
                '\$${(rental!.operatorFeePerDay ?? 0).toStringAsFixed(2)}/day',
              ),
            ],
          ] else ...[
            _priceRow(
                '\$${product!.price.toStringAsFixed(2)}', '/${product!.unit}'),
            if (product!.originalPrice != null &&
                product!.originalPrice! > product!.price) ...[
              AppSpacing.gapSm,
              Text(
                'Was \$${product!.originalPrice!.toStringAsFixed(2)} — '
                '${(((product!.originalPrice! - product!.price) / product!.originalPrice!) * 100).toStringAsFixed(0)}% off',
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.accent),
              ),
            ],
            AppSpacing.gapSm,
            _subRow('Min order', '${product!.minOrder} ${product!.unit}'),
          ],
        ],
      ),
    );
  }

  Widget _priceRow(String amount, String unit) => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(amount,
              style: AppTextStyles.h1
                  .copyWith(color: AppColors.primary, fontSize: 32)),
          const SizedBox(width: 6),
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(unit, style: AppTextStyles.bodySmall),
          ),
        ],
      );

  Widget _subRow(String label, String value) => Row(
        children: [
          Expanded(child: Text(label, style: AppTextStyles.bodySmall)),
          Text(value, style: AppTextStyles.labelLarge.copyWith(fontSize: 14)),
        ],
      );
}

// ============================================================
// TABS SEGMENT
// ============================================================
class _TabsSegment extends StatelessWidget {
  final List<String> tabs;
  final int selected;
  final ValueChanged<int> onChange;

  const _TabsSegment({
    required this.tabs,
    required this.selected,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          for (int i = 0; i < tabs.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChange(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color:
                        i == selected ? AppColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    tabs[i],
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: i == selected
                          ? AppColors.textOnPrimary
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================
// TAB CONTENT (3 sub-tabs)
// ============================================================
class _TabContent extends StatelessWidget {
  final int tab;
  final ProductModel? product;
  final RentalItemModel? rental;
  const _TabContent({required this.tab, this.product, this.rental});

  @override
  Widget build(BuildContext context) {
    if (tab == 0) return _specs();
    if (tab == 1) return _requirements();
    return _logistics();
  }

  Widget _specs() {
    final items = <(String, String, IconData)>[];
    if (rental != null) {
      final r = rental!;
      items.addAll([
        ('Daily rate', '\$${r.dailyRate.toStringAsFixed(2)}',
            Icons.attach_money_rounded),
        ('Quantity available', '${r.quantity}',
            Icons.inventory_2_outlined),
        ('Condition', r.condition, Icons.verified_outlined),
        ('Grace period', '${r.gracePeriodMinutes} min',
            Icons.schedule_outlined),
      ]);
    } else if (product != null) {
      final p = product!;
      items.addAll([
        ('Price', '\$${p.price.toStringAsFixed(2)}/${p.unit}',
            Icons.attach_money_rounded),
        ('Stock', '${p.stock} ${p.unit}', Icons.inventory_2_outlined),
        ('Min order', '${p.minOrder}', Icons.shopping_basket_outlined),
        ('Condition', p.condition, Icons.verified_outlined),
      ]);
    }
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.35,
      children: [
        for (final (label, value, icon) in items)
          _SpecCard(label: label, value: value, icon: icon),
      ],
    );
  }

  Widget _requirements() {
    final items = <String>[
      if (rental != null && rental!.requiresOperator)
        'Certified operator required (\$${(rental!.operatorFeePerDay ?? 0).toStringAsFixed(2)}/day)',
      if (rental != null && rental!.deposit > 0)
        'Security deposit \$${rental!.deposit.toStringAsFixed(2)} required',
      if (rental != null)
        'Late return fee: \$${rental!.lateFeePerHour.toStringAsFixed(2)}/hour after grace',
      if (product != null) 'Government ID for delivery verification',
      if (product != null)
        'Minimum order: ${product!.minOrder} ${product!.unit}',
      'Payment confirmed before dispatch',
    ];
    return _BulletList(items: items);
  }

  Widget _logistics() {
    final items = <String>[
      if (rental != null && rental!.deliveryAvailable)
        'Delivery available — \$${(rental!.deliveryFee ?? 0).toStringAsFixed(2)} flat fee'
      else if (rental != null)
        'Customer pickup only',
      'Mogadishu Banaadir: same-day delivery',
      'Outside Benadir: next-day with surcharge',
      if (product != null)
        'Bulk pricing available for orders > ${product!.minOrder * 10} ${product!.unit}',
    ];
    return _BulletList(items: items);
  }
}

class _SpecCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _SpecCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: AppTextStyles.bodySmall)),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 14, color: AppColors.primary),
              ),
            ],
          ),
          const Spacer(),
          Text(value,
              style: AppTextStyles.h3.copyWith(fontSize: 18),
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

class _BulletList extends StatelessWidget {
  final List<String> items;
  const _BulletList({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int i = 0; i < items.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_rounded,
                      color: AppColors.primary, size: 14),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(items[i], style: AppTextStyles.bodyMedium),
                ),
              ],
            ),
            if (i < items.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// RENTAL RULES
// ============================================================
class _RentalRules extends StatelessWidget {
  final RentalItemModel rental;
  const _RentalRules({required this.rental});

  @override
  Widget build(BuildContext context) {
    final rules = <String>[
      'Grace period: ${rental.gracePeriodMinutes} minutes after return deadline',
      'Late fee: \$${rental.lateFeePerHour.toStringAsFixed(2)} per hour after grace',
      if (rental.deposit > 0)
        'Deposit \$${rental.deposit.toStringAsFixed(2)} refunded after inspection',
      if (rental.requiresOperator) 'Certified operator provided with unit',
    ];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Rental rules', style: AppTextStyles.h4),
          AppSpacing.gapMd,
          for (final r in rules)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline,
                      size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(r, style: AppTextStyles.bodyMedium)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================
// BOTTOM BAR
// ============================================================
class _BottomBar extends StatelessWidget {
  final bool isRental;
  final double price;
  final String unit;
  final VoidCallback onPrimary;

  const _BottomBar({
    required this.isRental,
    required this.price,
    required this.unit,
    required this.onPrimary,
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
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '\$${price.toStringAsFixed(2)}',
                  style: AppTextStyles.h2
                      .copyWith(color: AppColors.primary, fontSize: 22),
                ),
                Text(unit, style: AppTextStyles.bodySmall),
              ],
            ),
            AppSpacing.wLg,
            Expanded(
              child: PrimaryGradientButton(
                label: isRental ? 'Book Now' : 'Add to Cart',
                icon: isRental
                    ? Icons.calendar_today_outlined
                    : Icons.shopping_bag_outlined,
                onPressed: onPrimary,
                expand: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// VISIT SHOP STRIP
// ============================================================
class _VisitShopStrip extends ConsumerWidget {
  final String shopId;
  const _VisitShopStrip({required this.shopId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(shopDetailProvider(shopId));
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ShopProfileScreen(shopId: shopId),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.storefront_outlined,
                  color: AppColors.primary, size: 22),
            ),
            AppSpacing.wMd,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  async.when(
                    data: (shop) => Row(
                      children: [
                        Flexible(
                          child: Text(
                            shop.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelLarge
                                .copyWith(fontSize: 14),
                          ),
                        ),
                        if (shop.isApproved) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.verified_rounded,
                              size: 14, color: AppColors.primary),
                        ],
                      ],
                    ),
                    loading: () => Text('…',
                        style: AppTextStyles.labelLarge),
                    error: (_, __) => Text('Shop',
                        style: AppTextStyles.labelLarge),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.t('visitShop'),
                    style: AppTextStyles.bodySmall
                        .copyWith(color: AppColors.primary),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
