import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import '../../core/widgets/pill_tag.dart';
import '../../core/widgets/primary_gradient_button.dart';
import '../cart/cart_controller.dart';
import '../catalog/data/rental_item_model.dart';

/// Dedicated booking screen: pick dates, see live cost breakdown, confirm.
/// Replaces the inline-dialog flow from EquipmentDetailsScreen for rentals.
class RentalBookingScreen extends ConsumerStatefulWidget {
  final RentalItemModel rental;
  const RentalBookingScreen({super.key, required this.rental});

  @override
  ConsumerState<RentalBookingScreen> createState() =>
      _RentalBookingScreenState();
}

class _RentalBookingScreenState extends ConsumerState<RentalBookingScreen> {
  late DateTime _start;
  late DateTime _end;
  int _qty = 1;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _start = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
    _end = _start.add(const Duration(days: 5));
  }

  int get _days => _end.difference(_start).inDays.clamp(1, 365);
  double get _rentalCost => widget.rental.dailyRate * _days * _qty;
  double get _deposit => widget.rental.deposit * _qty;
  double get _grandTotal => _rentalCost + _deposit;

  Future<void> _pickDates() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now().add(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: _start, end: _end),
      helpText: 'Pick rental dates',
      saveText: 'CONFIRM',
    );
    if (range != null) {
      setState(() {
        _start = range.start;
        _end = range.end;
      });
    }
  }

  Future<void> _confirm() async {
    setState(() => _submitting = true);
    try {
      await ref.read(cartControllerProvider.notifier).addRental(
            rentalItemId: widget.rental.id,
            quantity: _qty,
            startDate: _start,
            endDate: _end,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${widget.rental.name} booked')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: c.textPrimary),
        title: Text(
          context.t('rentalBooking'),
          style: AppTextStyles.h3.copyWith(color: c.textPrimary),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  _ItemCard(rental: widget.rental),
                  AppSpacing.gapLg,
                  _DateRow(
                    start: _start,
                    end: _end,
                    days: _days,
                    onPickDates: _pickDates,
                  ),
                  AppSpacing.gapLg,
                  _QtyCard(
                    qty: _qty,
                    maxQty: widget.rental.quantity,
                    onChange: (v) => setState(() => _qty = v),
                  ),
                  AppSpacing.gapLg,
                  _CostCard(
                    dailyRate: widget.rental.dailyRate,
                    days: _days,
                    qty: _qty,
                    rentalCost: _rentalCost,
                    deposit: _deposit,
                    grandTotal: _grandTotal,
                  ),
                ],
              ),
            ),
            _ConfirmBar(
              total: _grandTotal,
              submitting: _submitting,
              onConfirm: _confirm,
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// Item card
// ──────────────────────────────────────────────────────────────────────

class _ItemCard extends StatelessWidget {
  final RentalItemModel rental;
  const _ItemCard({required this.rental});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: c.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.precision_manufacturing_outlined,
                color: c.primary, size: 30),
          ),
          AppSpacing.wMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rental.name,
                    style: AppTextStyles.h4.copyWith(color: c.textPrimary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Row(
                  children: [
                    PillTag.cyan('Qty ${rental.quantity}'),
                    AppSpacing.wSm,
                    Text(
                      '\$${rental.dailyRate.toStringAsFixed(2)}${context.t('perDay')}',
                      style: AppTextStyles.bodySmall
                          .copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// Date row
// ──────────────────────────────────────────────────────────────────────

class _DateRow extends StatelessWidget {
  final DateTime start;
  final DateTime end;
  final int days;
  final VoidCallback onPickDates;
  const _DateRow({
    required this.start,
    required this.end,
    required this.days,
    required this.onPickDates,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onPickDates,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: c.border),
        ),
        child: Column(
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
                  child: Icon(Icons.calendar_month_outlined,
                      color: c.primary, size: 18),
                ),
                AppSpacing.wMd,
                Expanded(
                  child: Text(
                    context.t('pickDates'),
                    style: AppTextStyles.h4.copyWith(color: c.textPrimary),
                  ),
                ),
                Icon(Icons.edit_outlined, color: c.textSecondary, size: 18),
              ],
            ),
            AppSpacing.gapMd,
            Row(
              children: [
                Expanded(
                  child: _dateBox(context, context.t('startDate'), start),
                ),
                AppSpacing.wSm,
                Icon(Icons.arrow_forward_rounded, color: c.textSecondary),
                AppSpacing.wSm,
                Expanded(
                  child: _dateBox(context, context.t('endDate'), end),
                ),
              ],
            ),
            AppSpacing.gapMd,
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: c.primarySoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.schedule_outlined, color: c.primary, size: 14),
                  const SizedBox(width: 6),
                  Text(
                    '$days ${context.t('daysWord')}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: c.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dateBox(BuildContext context, String label, DateTime d) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(),
              style: AppTextStyles.caption.copyWith(
                color: c.textSecondary,
                fontSize: 10,
                letterSpacing: 0.4,
                fontWeight: FontWeight.w700,
              )),
          const SizedBox(height: 4),
          Text('${d.day}/${d.month}/${d.year}',
              style: AppTextStyles.h4.copyWith(color: c.textPrimary)),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// Qty card (stepper)
// ──────────────────────────────────────────────────────────────────────

class _QtyCard extends StatelessWidget {
  final int qty;
  final int maxQty;
  final ValueChanged<int> onChange;
  const _QtyCard({
    required this.qty,
    required this.maxQty,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: c.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.inventory_2_outlined,
                color: c.primary, size: 18),
          ),
          AppSpacing.wMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Quantity',
                    style:
                        AppTextStyles.h4.copyWith(color: c.textPrimary)),
                Text('Max $maxQty available',
                    style: AppTextStyles.bodySmall
                        .copyWith(color: c.textSecondary)),
              ],
            ),
          ),
          _stepBtn(context, Icons.remove_rounded,
              qty > 1 ? () => onChange(qty - 1) : null),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(
              '$qty',
              style: AppTextStyles.h3.copyWith(color: c.textPrimary),
            ),
          ),
          _stepBtn(context, Icons.add_rounded,
              qty < maxQty ? () => onChange(qty + 1) : null),
        ],
      ),
    );
  }

  Widget _stepBtn(BuildContext context, IconData icon, VoidCallback? onTap) {
    final c = context.colors;
    return Material(
      color: onTap == null ? c.border : c.primary,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(icon,
              color: onTap == null ? c.textSecondary : c.textOnPrimary,
              size: 16),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// Cost breakdown card
// ──────────────────────────────────────────────────────────────────────

class _CostCard extends StatelessWidget {
  final double dailyRate;
  final int days;
  final int qty;
  final double rentalCost;
  final double deposit;
  final double grandTotal;

  const _CostCard({
    required this.dailyRate,
    required this.days,
    required this.qty,
    required this.rentalCost,
    required this.deposit,
    required this.grandTotal,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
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
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: c.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.summarize_outlined,
                    color: c.primary, size: 18),
              ),
              AppSpacing.wMd,
              Text(context.t('estCost'),
                  style: AppTextStyles.h4.copyWith(color: c.textPrimary)),
            ],
          ),
          AppSpacing.gapMd,
          _row(
            context,
            '\$${dailyRate.toStringAsFixed(2)} × $days ${context.t('daysWord')} × $qty',
            rentalCost,
          ),
          if (deposit > 0) ...[
            AppSpacing.gapSm,
            _row(context, context.t('addDeposit'), deposit),
          ],
          AppSpacing.gapMd,
          Container(height: 1, color: c.border),
          AppSpacing.gapMd,
          Row(
            children: [
              Expanded(
                child: Text(context.t('grandTotal'),
                    style: AppTextStyles.labelLarge
                        .copyWith(color: c.textPrimary)),
              ),
              Text(
                '\$${grandTotal.toStringAsFixed(2)}',
                style: AppTextStyles.h2
                    .copyWith(color: c.primary, fontSize: 22),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String label, double value) {
    final c = context.colors;
    return Row(
      children: [
        Expanded(
          child: Text(label,
              style: AppTextStyles.bodyMedium.copyWith(color: c.textSecondary)),
        ),
        Text('\$${value.toStringAsFixed(2)}',
            style:
                AppTextStyles.labelLarge.copyWith(color: c.textPrimary)),
      ],
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// Confirm bar
// ──────────────────────────────────────────────────────────────────────

class _ConfirmBar extends StatelessWidget {
  final double total;
  final bool submitting;
  final VoidCallback onConfirm;
  const _ConfirmBar({
    required this.total,
    required this.submitting,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        boxShadow: const [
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
        child: PrimaryGradientButton(
          label: submitting
              ? 'Saving…'
              : '${context.t('confirmBooking')}  ·  \$${total.toStringAsFixed(2)}',
          icon: Icons.check_circle_outline_rounded,
          onPressed: submitting ? null : onConfirm,
          expand: true,
          height: 56,
        ),
      ),
    );
  }
}
