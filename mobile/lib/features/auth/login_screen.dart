import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/app/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import '../../core/widgets/primary_gradient_button.dart';
import 'auth_controller.dart';
import 'register_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phone = TextEditingController(text: '+252611234567');
  final _password = TextEditingController(text: 'password123');
  bool _obscure = true;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    try {
      await ref
          .read(authControllerProvider.notifier)
          .login(_phone.text.trim(), _password.text);
      if (!mounted) return;
      Navigator.pop(context);
    } catch (_) {/* error surfaced in state */}
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                child: const Icon(Icons.engineering_outlined,
                    color: Colors.white, size: 36),
              ),
              AppSpacing.gapLg,
              Text(context.t('welcomeToIdilsan'),
                  style: AppTextStyles.h1.copyWith(color: c.textPrimary)),
              const SizedBox(height: 4),
              Text(
                context.t('signInSubtitle'),
                style: AppTextStyles.bodyMedium
                    .copyWith(color: c.textSecondary),
              ),
              AppSpacing.gapXl,
              _label(context, context.t('phone')),
              const SizedBox(height: 6),
              TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.phone_outlined),
                  hintText: '+252611234567 or 06...',
                ),
              ),
              AppSpacing.gapLg,
              _label(context, context.t('password')),
              const SizedBox(height: 6),
              TextField(
                controller: _password,
                obscureText: _obscure,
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
                          style: AppTextStyles.bodySmall
                              .copyWith(color: c.error),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              AppSpacing.gapXl,
              PrimaryGradientButton(
                label:
                    auth.loading ? context.t('signingIn') : context.t('signIn'),
                onPressed: auth.loading ? null : _submit,
                expand: true,
                height: 54,
              ),
              AppSpacing.gapLg,
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    context.t('noAccount'),
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: c.textSecondary),
                  ),
                  const SizedBox(width: 4),
                  TextButton(
                    onPressed: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const RegisterScreen(),
                      ),
                    ),
                    child: Text(context.t('registerLink')),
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
