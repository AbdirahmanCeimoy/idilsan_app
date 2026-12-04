import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import '../../core/widgets/primary_gradient_button.dart';
import 'auth_controller.dart';
import 'otp_verify_screen.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneCtrl = TextEditingController(text: '+2526');
  final _nameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _nameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    try {
      final devOtp = await ref.read(authControllerProvider.notifier).register(
            phone: _phoneCtrl.text.trim(),
            name: _nameCtrl.text.trim(),
            password: _passwordCtrl.text,
          );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OtpVerifyScreen(
            phone: _phoneCtrl.text.trim(),
            devOtp: devOtp,
          ),
        ),
      );
    } catch (_) {
      // error shown via auth.error
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final auth = ref.watch(authControllerProvider);

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: [
              Material(
                color: c.surface,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.pop(context),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(Icons.arrow_back, color: c.textPrimary),
                  ),
                ),
              ),
              AppSpacing.gapXl,
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  gradient: c.primaryGradient,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.person_add_alt_1_outlined,
                    color: Colors.white, size: 36),
              ),
              AppSpacing.gapLg,
              Text(
                context.t('createAccount'),
                style: AppTextStyles.h1.copyWith(color: c.textPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                context.t('registerSubtitle'),
                style:
                    AppTextStyles.bodyMedium.copyWith(color: c.textSecondary),
              ),
              AppSpacing.gapXl,
              _label(context, context.t('fullName')),
              const SizedBox(height: 6),
              TextFormField(
                controller: _nameCtrl,
                validator: (v) =>
                    (v?.trim().length ?? 0) < 2 ? 'Name is too short' : null,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.person_outline),
                  hintText: context.t('namePlaceholder'),
                ),
              ),
              AppSpacing.gapLg,
              _label(context, context.t('phone')),
              const SizedBox(height: 6),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                validator: (v) {
                  final x = v?.trim() ?? '';
                  if (!x.startsWith('+')) return 'Must start with +252';
                  if (x.length < 10) return 'Phone is too short';
                  return null;
                },
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.phone_outlined),
                  hintText: '+252611234567',
                ),
              ),
              AppSpacing.gapLg,
              _label(context, context.t('choosePassword')),
              const SizedBox(height: 6),
              TextFormField(
                controller: _passwordCtrl,
                obscureText: _obscure,
                validator: (v) =>
                    (v?.length ?? 0) < 8 ? 'At least 8 characters' : null,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
              if (auth.error != null) ...[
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
                        child: Text(
                          auth.error!,
                          style:
                              AppTextStyles.bodySmall.copyWith(color: c.error),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              AppSpacing.gapXl,
              PrimaryGradientButton(
                label: auth.loading
                    ? context.t('registering')
                    : context.t('register'),
                onPressed: auth.loading ? null : _submit,
                expand: true,
                height: 54,
              ),
              AppSpacing.gapLg,
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    context.t('haveAccount'),
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: c.textSecondary),
                  ),
                  const SizedBox(width: 4),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(context.t('signInLink')),
                  ),
                ],
              ),
            ],
          ),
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
