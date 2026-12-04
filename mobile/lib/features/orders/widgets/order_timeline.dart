import 'package:flutter/material.dart';

import '../../../core/app/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/idilsan_theme.dart';

/// Vertical stepper showing where an order is in its lifecycle.
/// Highlights the current status, greys out upcoming steps, marks
/// cancelled/refunded with a dedicated end state.
class OrderTimeline extends StatelessWidget {
  final String status;
  final DateTime createdAt;

  const OrderTimeline({
    super.key,
    required this.status,
    required this.createdAt,
  });

  static const _flow = [
    'pending',
    'confirmed',
    'processing',
    'shipping',
    'delivered',
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (status == 'cancelled' || status == 'refunded') {
      return _EndStateCard(status: status);
    }

    final currentIdx = _flow.indexOf(status);
    final steps = <_StepData>[
      _StepData(
        icon: Icons.receipt_long_outlined,
        label: context.t('timelinePlaced'),
        time: _formatTime(createdAt),
      ),
      _StepData(
        icon: Icons.verified_outlined,
        label: context.t('timelineConfirmed'),
      ),
      _StepData(
        icon: Icons.inventory_2_outlined,
        label: context.t('timelineProcessing'),
      ),
      _StepData(
        icon: Icons.local_shipping_outlined,
        label: context.t('timelineShipping'),
      ),
      _StepData(
        icon: Icons.task_alt_rounded,
        label: context.t('timelineDelivered'),
      ),
    ];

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
              Icon(Icons.timeline_rounded, size: 18, color: c.primary),
              const SizedBox(width: 8),
              Text(context.t('orderProgress'),
                  style: AppTextStyles.h4.copyWith(color: c.textPrimary)),
            ],
          ),
          AppSpacing.gapMd,
          for (int i = 0; i < steps.length; i++)
            _Step(
              icon: steps[i].icon,
              label: steps[i].label,
              time: steps[i].time,
              state: _stateFor(i, currentIdx),
              isLast: i == steps.length - 1,
            ),
        ],
      ),
    );
  }

  _StepState _stateFor(int idx, int currentIdx) {
    if (currentIdx < 0) return _StepState.upcoming;
    if (idx < currentIdx) return _StepState.done;
    if (idx == currentIdx) return _StepState.current;
    return _StepState.upcoming;
  }

  String _formatTime(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final ap = d.hour >= 12 ? 'PM' : 'AM';
    final m = d.minute.toString().padLeft(2, '0');
    return '${months[d.month - 1]} ${d.day} · $h:$m $ap';
  }
}

enum _StepState { done, current, upcoming }

class _StepData {
  final IconData icon;
  final String label;
  final String? time;
  const _StepData({required this.icon, required this.label, this.time});
}

class _Step extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? time;
  final _StepState state;
  final bool isLast;

  const _Step({
    required this.icon,
    required this.label,
    required this.state,
    required this.isLast,
    this.time,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg, label_) = switch (state) {
      _StepState.done => (c.success, Colors.white, c.textPrimary),
      _StepState.current => (c.primary, Colors.white, c.textPrimary),
      _StepState.upcoming => (c.border, c.textSecondary, c.textSecondary),
    };
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: bg,
                  boxShadow: state == _StepState.current
                      ? [
                          BoxShadow(
                            color: c.primary.withValues(alpha: 0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  state == _StepState.done ? Icons.check_rounded : icon,
                  color: fg,
                  size: 16,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: state == _StepState.done ? c.success : c.border,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: AppTextStyles.labelLarge.copyWith(
                            color: label_,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      if (state == _StepState.current)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: c.primarySoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            context.t('timelineNow'),
                            style: AppTextStyles.caption.copyWith(
                              color: c.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 10,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (time != null) ...[
                    const SizedBox(height: 2),
                    Text(time!,
                        style: AppTextStyles.caption
                            .copyWith(color: c.textSecondary)),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────

class _EndStateCard extends StatelessWidget {
  final String status;
  const _EndStateCard({required this.status});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isCancelled = status == 'cancelled';
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: isCancelled ? c.errorSoft : c.warningSoft,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: isCancelled ? c.error : c.warning),
      ),
      child: Row(
        children: [
          Icon(
            isCancelled ? Icons.cancel_outlined : Icons.undo_rounded,
            color: isCancelled ? c.error : c.warning,
            size: 28,
          ),
          AppSpacing.wMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCancelled
                      ? context.t('timelineCancelled')
                      : context.t('timelineRefunded'),
                  style: AppTextStyles.h4.copyWith(color: c.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  isCancelled
                      ? context.t('timelineCancelledHint')
                      : context.t('timelineRefundedHint'),
                  style: AppTextStyles.bodySmall
                      .copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
