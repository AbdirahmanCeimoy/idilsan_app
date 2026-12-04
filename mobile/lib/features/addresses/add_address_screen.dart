import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/providers.dart';
import '../../core/app/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';

/// Simple form to create a delivery address.
/// Pops with `true` once the backend confirms creation.
class AddAddressScreen extends ConsumerStatefulWidget {
  const AddAddressScreen({super.key});

  @override
  ConsumerState<AddAddressScreen> createState() => _AddAddressScreenState();
}

class _AddAddressScreenState extends ConsumerState<AddAddressScreen> {
  final _formKey = GlobalKey<FormState>();
  final _labelCtrl = TextEditingController(text: 'Site');
  final _cityCtrl = TextEditingController(text: 'Mogadishu');
  final _districtCtrl = TextEditingController();
  final _streetCtrl = TextEditingController();
  final _landmarkCtrl = TextEditingController();

  bool _submitting = false;

  @override
  void dispose() {
    _labelCtrl.dispose();
    _cityCtrl.dispose();
    _districtCtrl.dispose();
    _streetCtrl.dispose();
    _landmarkCtrl.dispose();
    super.dispose();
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
          context.t('addAddress'),
          style: AppTextStyles.h3.copyWith(color: c.textPrimary),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            _field(
              context: context,
              controller: _labelCtrl,
              label: context.t('addressLabel'),
              required: true,
              icon: Icons.label_outline,
            ),
            AppSpacing.gapMd,
            _field(
              context: context,
              controller: _cityCtrl,
              label: context.t('addressCity'),
              required: true,
              icon: Icons.location_city_outlined,
            ),
            AppSpacing.gapMd,
            _field(
              context: context,
              controller: _districtCtrl,
              label: context.t('addressDistrict'),
              icon: Icons.map_outlined,
            ),
            AppSpacing.gapMd,
            _field(
              context: context,
              controller: _streetCtrl,
              label: context.t('addressStreet'),
              icon: Icons.add_road_outlined,
            ),
            AppSpacing.gapMd,
            _field(
              context: context,
              controller: _landmarkCtrl,
              label: context.t('addressLandmark'),
              icon: Icons.push_pin_outlined,
            ),
            AppSpacing.gapXl,
            FilledButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(context.t('save')),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field({
    required BuildContext context,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool required = false,
  }) {
    return TextFormField(
      controller: controller,
      validator: required
          ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
          : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);
    try {
      await ref.read(addressRepoProvider).create(
            label: _labelCtrl.text.trim(),
            city: _cityCtrl.text.trim(),
            district: _districtCtrl.text.trim().isEmpty
                ? null
                : _districtCtrl.text.trim(),
            street: _streetCtrl.text.trim().isEmpty
                ? null
                : _streetCtrl.text.trim(),
            landmark: _landmarkCtrl.text.trim().isEmpty
                ? null
                : _landmarkCtrl.text.trim(),
          );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    }
  }
}
