import 'package:flutter/material.dart';

import '../../../core/app/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/idilsan_theme.dart';
import '../../../core/widgets/primary_gradient_button.dart';

/// Bottom sheet for cancelling an order. Collects a preset reason or a
/// typed note, enforces the backend's min-5-char rule, and returns the
/// final reason string on confirm (or null on dismiss).
///
/// Use with `showModalBottomSheet<String>` and await the result.
class CancelOrderSheet extends StatefulWidget {
  final String orderNumber;
  const CancelOrderSheet({super.key, required this.orderNumber});

  @override
  State<CancelOrderSheet> createState() => _CancelOrderSheetState();
}

class _CancelOrderSheetState extends State<CancelOrderSheet> {
  int _presetIdx = 0;
  final _note = TextEditingController();
  bool _submitting = false;
  String? _error;

  // Index 0..3 are preset labels; index 4 is "Other" → requires note.
  static const _presetKeys = [
    'cancelReasonChanged',
    'cancelReasonWrong',
    'cancelReasonTooSlow',
    'cancelReasonDup',
    'cancelReasonOther',
  ];

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  bool get _isOther => _presetIdx == _presetKeys.length - 1;

  String _finalReason(BuildContext context) {
    final note = _note.text.trim();
    if (_isOther) return note;
    final preset = context.t(_presetKeys[_presetIdx]);
    if (note.isEmpty) return preset;
    return '$preset — $note';
  }

  void _submit() {
    final r = _finalReason(context);
    if (r.length < 5) {
      setState(() => _error = context.t('cancelReasonTooShort'));
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    Navigator.pop(context, r);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: c.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: c.errorSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.cancel_outlined, color: c.error),
                  ),
                  AppSpacing.wMd,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.t('cancelOrderTitle'),
                            style: AppTextStyles.h3
                                .copyWith(color: c.textPrimary)),
                        Text(
                          '${context.t('order')} #${widget.orderNumber}',
                          style: AppTextStyles.bodySmall
                              .copyWith(color: c.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              AppSpacing.gapLg,
              Text(context.t('cancelPickReason'),
                  style: AppTextStyles.labelLarge.copyWith(
                    color: c.textSecondary,
                    fontSize: 13,
                  )),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (int i = 0; i < _presetKeys.length; i++)
                    ChoiceChip(
                      label: Text(context.t(_presetKeys[i])),
                      selected: _presetIdx == i,
                      onSelected: (_) => setState(() {
                        _presetIdx = i;
                        _error = null;
                      }),
                    ),
                ],
              ),
              AppSpacing.gapLg,
              Text(
                _isOther
                    ? context.t('cancelReasonRequired')
                    : context.t('cancelReasonOptional'),
                style: AppTextStyles.labelLarge.copyWith(
                  color: c.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _note,
                minLines: 2,
                maxLines: 4,
                maxLength: 500,
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                decoration: InputDecoration(
                  hintText: context.t('cancelReasonHint'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.error_outline, size: 16, color: c.error),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(_error!,
                          style: AppTextStyles.bodySmall
                              .copyWith(color: c.error)),
                    ),
                  ],
                ),
              ],
              AppSpacing.gapLg,
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.warningSoft,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: c.warning, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.t('cancelRefundNote'),
                        style: AppTextStyles.bodySmall
                            .copyWith(color: c.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
              AppSpacing.gapLg,
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: c.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                      ),
                      onPressed: _submitting
                          ? null
                          : () => Navigator.pop(context),
                      child: Text(context.t('keepOrder'),
                          style: AppTextStyles.labelLarge
                              .copyWith(color: c.textPrimary)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: PrimaryGradientButton(
                      label: context.t('cancelOrder'),
                      icon: Icons.cancel_outlined,
                      onPressed: _submitting ? null : _submit,
                      expand: true,
                      height: 50,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
