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
import '../catalog/data/product_model.dart';
import '../uploads/widgets/image_picker_row.dart';

/// Add OR edit a product. Pass [product] to edit; omit for create.
class AddProductScreen extends ConsumerStatefulWidget {
  final ProductModel? product;
  const AddProductScreen({super.key, this.product});

  @override
  ConsumerState<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends ConsumerState<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _unit;
  late final TextEditingController _stock;
  late final TextEditingController _minOrder;
  late final TextEditingController _description;
  late String _condition;
  String? _categoryId;
  List<String> _images = const [];
  bool _submitting = false;
  String? _error;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _name = TextEditingController(text: p?.name ?? '');
    _price =
        TextEditingController(text: p == null ? '' : p.price.toStringAsFixed(2));
    _unit = TextEditingController(text: p?.unit ?? 'piece');
    _stock = TextEditingController(text: (p?.stock ?? 0).toString());
    _minOrder = TextEditingController(text: (p?.minOrder ?? 1).toString());
    _description = TextEditingController(text: p?.description ?? '');
    _condition = p?.condition ?? 'new';
    _categoryId = p?.categoryId;
    _images = p?.images ?? const [];
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _unit.dispose();
    _stock.dispose();
    _minOrder.dispose();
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
        await repo.updateProduct(
          widget.product!.id,
          categoryId: _categoryId!,
          name: _name.text.trim(),
          price: double.parse(_price.text.trim()),
          unit: _unit.text.trim(),
          stock: int.parse(_stock.text.trim()),
          minOrder: int.parse(_minOrder.text.trim()),
          condition: _condition,
          description: _description.text.trim(),
          images: _images,
        );
      } else {
        await repo.createProduct(
          categoryId: _categoryId!,
          name: _name.text.trim(),
          price: double.parse(_price.text.trim()),
          unit: _unit.text.trim(),
          stock: int.parse(_stock.text.trim()),
          minOrder: int.parse(_minOrder.text.trim()),
          condition: _condition,
          description: _description.text.trim(),
          images: _images,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(_isEdit
                ? context.t('productUpdated')
                : context.t('productCreated'))),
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
    final catsAsync = ref.watch(categoriesProvider('material'));

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: c.textPrimary),
        title: Text(
          _isEdit ? context.t('editProduct') : context.t('addProduct'),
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
            _label(context, context.t('productName')),
            const SizedBox(height: 6),
            TextFormField(
              controller: _name,
              validator: (v) => (v?.trim().length ?? 0) < 2
                  ? 'Enter at least 2 characters'
                  : null,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.inventory_2_outlined),
                hintText: context.t('productNameHint'),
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
                      _label(context, context.t('price')),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _price,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9.]')),
                        ],
                        validator: (v) {
                          final p = double.tryParse(v?.trim() ?? '');
                          if (p == null || p <= 0) return 'Enter a price';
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
                      _label(context, context.t('unit')),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _unit,
                        validator: (v) =>
                            (v?.trim().isEmpty ?? true) ? 'Unit' : null,
                        decoration: const InputDecoration(
                          hintText: 'bag · piece · kg',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            AppSpacing.gapLg,
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label(context, context.t('stock')),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _stock,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(hintText: '0'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label(context, context.t('minOrder')),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _minOrder,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(hintText: '1'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            AppSpacing.gapLg,
            _label(context, context.t('condition')),
            const SizedBox(height: 6),
            Row(
              children: [
                for (final cond in const ['new', 'used', 'refurbished']) ...[
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(cond.toUpperCase()),
                      selected: _condition == cond,
                      onSelected: (_) =>
                          setState(() => _condition = cond),
                    ),
                  ),
                ],
              ],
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
                      : context.t('createProduct')),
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
