import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import '../../core/widgets/primary_gradient_button.dart';
import 'auth_controller.dart';

/// 6-digit OTP verification. In dev the code arrives via API response and is
/// shown on screen as a shortcut. In production the dev banner never appears.
class OtpVerifyScreen extends ConsumerStatefulWidget {
  final String phone;
  final String? devOtp;

  const OtpVerifyScreen({super.key, required this.phone, this.devOtp});

  @override
  ConsumerState<OtpVerifyScreen> createState() => _OtpVerifyScreenState();
}

class _OtpVerifyScreenState extends ConsumerState<OtpVerifyScreen> {
  final _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.devOtp != null) _ctrl.text = widget.devOtp!;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final code = _ctrl.text.trim();
    if (code.length != 6) return;
    try {
      await ref
          .read(authControllerProvider.notifier)
          .verifyOtp(widget.phone, code);
      if (!mounted) return;
      // Pop twice: OtpVerifyScreen and the Register/Login screen it replaced.
      int pops = 0;
      Navigator.of(context).popUntil((_) => pops++ >= 2);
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
                child: const Icon(Icons.sms_outlined,
                    color: Colors.white, size: 36),
              ),
              AppSpacing.gapLg,
              Text(context.t('verifyTitle'),
                  style: AppTextStyles.h1.copyWith(color: c.textPrimary)),
              const SizedBox(height: 4),
              Text(
                '${context.t('verifySubtitle')} ${widget.phone}',
                style:
                    AppTextStyles.bodyMedium.copyWith(color: c.textSecondary),
              ),
              AppSpacing.gapXl,
              TextField(
                controller: _ctrl,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                style: AppTextStyles.h1.copyWith(
                  fontSize: 32,
                  letterSpacing: 12,
                  color: c.primary,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  counterText: '',
                  hintText: '······',
                  hintStyle: AppTextStyles.h1.copyWith(
                    fontSize: 32,
                    letterSpacing: 12,
                    color: c.textSecondary,
                  ),
                ),
              ),
              if (widget.devOtp != null) ...[
                AppSpacing.gapMd,
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: c.warningSoft,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.bug_report_outlined,
                          color: c.warning, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${context.t('devOtp')}: ${widget.devOtp}',
                          style: AppTextStyles.bodySmall
                              .copyWith(color: c.warning),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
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
                    ? context.t('verifying')
                    : context.t('verify'),
                onPressed: auth.loading ? null : _verify,
                expand: true,
                height: 54,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
