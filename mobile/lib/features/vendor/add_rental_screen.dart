import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/providers.dart';
import '../../core/app/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import '../../core/widgets/primary_gradient_button.dart';
import '../catalog/data/category_model.dart';
import '../catalog/data/rental_item_model.dart';
import '../uploads/widgets/image_picker_row.dart';

const _rentalConditions = ['new', 'excellent', 'good', 'fair'];

/// Add OR edit a rental item. Pass [item] to edit; omit for create.
class AddRentalScreen extends ConsumerStatefulWidget {
  final RentalItemModel? item;
  const AddRentalScreen({super.key, this.item});

  @override
  ConsumerState<AddRentalScreen> createState() => _AddRentalScreenState();
}

class _AddRentalScreenState extends ConsumerState<AddRentalScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _dailyRate;
  late final TextEditingController _deposit;
  late final TextEditingController _quantity;
  late final TextEditingController _description;
  late String _condition;
  bool _requiresOperator = false;
  String? _categoryId;
  List<String> _images = const [];
  bool _submitting = false;
  String? _error;

  bool get _isEdit => widget.item != null;

  @override
  void initState() {
    super.initState();
    final it = widget.item;
    _name = TextEditingController(text: it?.name ?? '');
    _dailyRate = TextEditingController(
        text: it == null ? '' : it.dailyRate.toStringAsFixed(2));
    _deposit = TextEditingController(
        text: it == null ? '0' : it.deposit.toStringAsFixed(2));
    _quantity = TextEditingController(text: (it?.quantity ?? 1).toString());
    _description = TextEditingController(text: it?.description ?? '');
    _condition = it?.condition ?? 'good';
    _requiresOperator = it?.requiresOperator ?? false;
    _categoryId = it?.categoryId;
    _images = it?.images ?? const [];
  }

  @override
  void dispose() {
    _name.dispose();
    _dailyRate.dispose();
    _deposit.dispose();
    _quantity.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_categoryId == null) {
      setState(() => _error = 'Please pick a category');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final repo = ref.read(catalogRepoProvider);
      if (_isEdit) {
        await repo.updateRentalItem(
          widget.item!.id,
          categoryId: _categoryId!,
          name: _name.text.trim(),
          dailyRate: double.parse(_dailyRate.text.trim()),
          deposit: double.parse(_deposit.text.trim()),
          quantity: int.parse(_quantity.text.trim()),
          condition: _condition,
          requiresOperator: _requiresOperator,
          description: _description.text.trim(),
          images: _images,
        );
      } else {
        await repo.createRentalItem(
          categoryId: _categoryId!,
          name: _name.text.trim(),
          dailyRate: double.parse(_dailyRate.text.trim()),
          deposit: double.parse(_deposit.text.trim()),
          quantity: int.parse(_quantity.text.trim()),
          condition: _condition,
          requiresOperator: _requiresOperator,
          description: _description.text.trim(),
          images: _images,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(_isEdit
                ? context.t('rentalUpdated')
                : context.t('rentalCreated'))),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final catsAsync = ref.watch(categoriesProvider('rental'));

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: c.textPrimary),
        title: Text(
          _isEdit ? context.t('editRental') : context.t('addRental'),
          style: AppTextStyles.h3.copyWith(color: c.textPrimary),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            ImagePickerRow(
              initialUrls: _images,
              onChanged: (urls) => setState(() => _images = urls),
            ),
            AppSpacing.gapLg,
            _label(context, context.t('rentalName')),
            const SizedBox(height: 6),
            TextFormField(
              controller: _name,
              validator: (v) => (v?.trim().length ?? 0) < 2
                  ? 'Enter at least 2 characters'
                  : null,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.construction_rounded),
                hintText: context.t('rentalNameHint'),
              ),
            ),
            AppSpacing.gapLg,
            _label(context, context.t('category')),
            const SizedBox(height: 6),
            catsAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('$e'),
              data: (cats) => _CategoryDropdown(
                categories: cats,
                value: _categoryId,
                onChanged: (v) => setState(() => _categoryId = v),
              ),
            ),
            AppSpacing.gapLg,
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label(context, context.t('dailyRate')),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _dailyRate,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9.]')),
                        ],
                        validator: (v) {
                          final p = double.tryParse(v?.trim() ?? '');
                          if (p == null || p <= 0) {
                            return 'Enter a daily rate';
                          }
                          return null;
                        },
                        decoration: const InputDecoration(
                          prefixText: '\$ ',
                          hintText: '0.00',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label(context, context.t('deposit')),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _deposit,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9.]')),
                        ],
                        validator: (v) {
                          final p = double.tryParse(v?.trim() ?? '');
                          if (p == null || p < 0) return 'Enter a deposit';
                          return null;
                        },
                        decoration: const InputDecoration(
                          prefixText: '\$ ',
                          hintText: '0.00',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            AppSpacing.gapLg,
            _label(context, context.t('quantity')),
            const SizedBox(height: 6),
            TextFormField(
              controller: _quantity,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(hintText: '1'),
            ),
            AppSpacing.gapLg,
            _label(context, context.t('condition')),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final cond in _rentalConditions)
                  ChoiceChip(
                    label: Text(cond.toUpperCase()),
                    selected: _condition == cond,
                    onSelected: (_) => setState(() => _condition = cond),
                  ),
              ],
            ),
            AppSpacing.gapLg,
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md, vertical: 4),
              decoration: BoxDecoration(
                color: c.surface,
                border: Border.all(color: c.border),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  context.t('requiresOperator'),
                  style: AppTextStyles.labelLarge
                      .copyWith(color: c.textPrimary),
                ),
                subtitle: Text(
                  context.t('requiresOperatorHint'),
                  style: AppTextStyles.bodySmall
                      .copyWith(color: c.textSecondary),
                ),
                value: _requiresOperator,
                activeColor: c.primary,
                onChanged: (v) => setState(() => _requiresOperator = v),
              ),
            ),
            AppSpacing.gapLg,
            _label(context, context.t('description')),
            const SizedBox(height: 6),
            TextFormField(
              controller: _description,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: context.t('descriptionHint'),
              ),
            ),
            if (_error != null) ...[
              AppSpacing.gapMd,
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.errorSoft,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: c.error, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(_error!,
                          style: AppTextStyles.bodySmall
                              .copyWith(color: c.error)),
                    ),
                  ],
                ),
              ),
            ],
            AppSpacing.gapXl,
            PrimaryGradientButton(
              label: _submitting
                  ? (_isEdit
                      ? context.t('saving')
                      : context.t('creating'))
                  : (_isEdit
                      ? context.t('saveChanges')
                      : context.t('createRental')),
              icon: Icons.check_rounded,
              onPressed: _submitting ? null : _submit,
              expand: true,
              height: 54,
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(BuildContext context, String text) => Text(
        text,
        style: AppTextStyles.labelLarge.copyWith(
          fontSize: 13,
          color: context.colors.textSecondary,
        ),
      );
}

class _CategoryDropdown extends StatelessWidget {
  final List<CategoryModel> categories;
  final String? value;
  final ValueChanged<String?> onChanged;

  const _CategoryDropdown({
    required this.categories,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: c.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: value,
          hint: Text(context.t('pickCategory'),
              style: AppTextStyles.bodyMedium
                  .copyWith(color: c.textSecondary)),
          items: [
            for (final cat in categories)
              DropdownMenuItem<String>(
                value: cat.id,
                child: Text(cat.name),
              ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}
