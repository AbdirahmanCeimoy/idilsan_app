import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/providers.dart';
import '../../core/app/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import '../../core/widgets/primary_gradient_button.dart';

const _cities = [
  'Mogadishu',
  'Hargeisa',
  'Bosaso',
  'Garowe',
  'Kismayo',
  'Baidoa',
  'Berbera',
  'Burao',
  'Beledweyne',
  'Galkayo',
];

/// One-time onboarding for a vendor to register their shop.
/// Submits to POST /api/shops, then pops with `true` on success so the
/// dashboard can invalidate myShopProvider and show the real content.
class CreateShopScreen extends ConsumerStatefulWidget {
  const CreateShopScreen({super.key});

  @override
  ConsumerState<CreateShopScreen> createState() => _CreateShopScreenState();
}

class _CreateShopScreenState extends ConsumerState<CreateShopScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _email = TextEditingController();
  final _district = TextEditingController();
  final _street = TextEditingController();
  final _description = TextEditingController();
  String _city = _cities.first;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _whatsapp.dispose();
    _email.dispose();
    _district.dispose();
    _street.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(shopRepoProvider).register(
            name: _name.text.trim(),
            phone: _phone.text.trim(),
            city: _city,
            description: _description.text.trim(),
            whatsapp: _whatsapp.text.trim(),
            email: _email.text.trim(),
            district: _district.text.trim(),
            street: _street.text.trim(),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('shopCreated'))),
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
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: c.textPrimary),
        title: Text(
          context.t('createShop'),
          style: AppTextStyles.h3.copyWith(color: c.textPrimary),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            _IntroCard(),
            AppSpacing.gapLg,
            _label(context, context.t('shopName')),
            const SizedBox(height: 6),
            TextFormField(
              controller: _name,
              validator: (v) => (v?.trim().length ?? 0) < 2
                  ? 'Enter at least 2 characters'
                  : null,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.storefront_outlined),
                hintText: context.t('shopNameHint'),
              ),
            ),
            AppSpacing.gapLg,
            _label(context, context.t('shopPhone')),
            const SizedBox(height: 6),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
              ],
              validator: _validatePhone,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.call_outlined),
                hintText: '+2526XXXXXXXX or 06XXXXXXXX',
              ),
            ),
            AppSpacing.gapLg,
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label(context, context.t('city')),
                      const SizedBox(height: 6),
                      _CityDropdown(
                        value: _city,
                        onChanged: (v) => setState(() => _city = v ?? _city),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label(context, context.t('districtOptional')),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _district,
                        decoration: const InputDecoration(
                          hintText: 'Hodan, Hamarweyne…',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            AppSpacing.gapLg,
            _label(context, context.t('streetOptional')),
            const SizedBox(height: 6),
            TextFormField(
              controller: _street,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.map_outlined),
                hintText: 'Makka Al-Mukarama Road',
              ),
            ),
            AppSpacing.gapLg,
            _label(context, context.t('whatsappOptional')),
            const SizedBox(height: 6),
            TextFormField(
              controller: _whatsapp,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
              ],
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.chat_outlined),
                hintText: '+252…',
              ),
            ),
            AppSpacing.gapLg,
            _label(context, context.t('emailOptional')),
            const SizedBox(height: 6),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              validator: (v) {
                final s = v?.trim() ?? '';
                if (s.isEmpty) return null;
                final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s);
                return ok ? null : 'Invalid email';
              },
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.alternate_email_outlined),
                hintText: 'shop@example.com',
              ),
            ),
            AppSpacing.gapLg,
            _label(context, context.t('shopDescription')),
            const SizedBox(height: 6),
            TextFormField(
              controller: _description,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: context.t('shopDescriptionHint'),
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
                  ? context.t('creating')
                  : context.t('createShop'),
              icon: Icons.check_rounded,
              onPressed: _submitting ? null : _submit,
              expand: true,
              height: 54,
            ),
            AppSpacing.gapMd,
            _ApprovalNote(),
          ],
        ),
      ),
    );
  }

  String? _validatePhone(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'Enter a phone number';
    final ok = RegExp(r'^(\+2526\d{8}|06\d{8})$').hasMatch(s);
    return ok ? null : 'Format: +2526XXXXXXXX or 06XXXXXXXX';
  }

  Widget _label(BuildContext context, String text) => Text(
        text,
        style: AppTextStyles.labelLarge.copyWith(
          fontSize: 13,
          color: context.colors.textSecondary,
        ),
      );
}

// ──────────────────────────────────────────────────────────────

class _IntroCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: c.primaryGradient,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.storefront_rounded,
                color: Colors.white, size: 26),
          ),
          AppSpacing.wMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.t('welcomeVendor'),
                  style: AppTextStyles.h4.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 2),
                Text(
                  context.t('welcomeVendorHint'),
                  style: AppTextStyles.bodySmall
                      .copyWith(color: Colors.white.withValues(alpha: 0.9)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────

class _CityDropdown extends StatelessWidget {
  final String value;
  final ValueChanged<String?> onChanged;

  const _CityDropdown({required this.value, required this.onChanged});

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
          items: [
            for (final city in _cities)
              DropdownMenuItem<String>(
                value: city,
                child: Text(city),
              ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────

class _ApprovalNote extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.warningSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Icon(Icons.schedule_rounded, color: c.warning, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.t('shopApprovalNote'),
              style: AppTextStyles.bodySmall
                  .copyWith(color: c.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
