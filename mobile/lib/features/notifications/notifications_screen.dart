import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/providers.dart';
import '../../core/app/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/idilsan_theme.dart';
import 'data/notification_model.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final listAsync = ref.watch(notificationsProvider);
    final unreadAsync = ref.watch(notificationsUnreadCountProvider);
    final filter = ref.watch(notificationFilterProvider);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: c.textPrimary),
        title: Row(
          children: [
            Text(
              context.t('notifications'),
              style: AppTextStyles.h3.copyWith(color: c.textPrimary),
            ),
            const SizedBox(width: 8),
            unreadAsync.maybeWhen(
              data: (n) => n > 0
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: c.error,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$n',
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
              orElse: () => const SizedBox.shrink(),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              final repo = ref.read(notificationRepoProvider);
              await repo.markAllRead();
              ref.invalidate(notificationsProvider);
              ref.invalidate(notificationsUnreadCountProvider);
            },
            icon: Icon(Icons.done_all_rounded, color: c.primary, size: 18),
            label: Text(
              context.t('markAllRead'),
              style: AppTextStyles.bodySmall.copyWith(
                color: c.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          _FilterBar(current: filter),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(notificationsProvider);
                ref.invalidate(notificationsUnreadCountProvider);
                await ref.read(notificationsProvider.future);
              },
              child: listAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (e, _) => _ErrorState(error: e, ref: ref),
                data: (items) => items.isEmpty
                    ? const _EmptyState()
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        physics: const AlwaysScrollableScrollPhysics(),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => AppSpacing.gapSm,
                        itemBuilder: (_, i) => _NotificationTile(
                          notif: items[i],
                          onDismissed: (n) async {
                            await ref
                                .read(notificationRepoProvider)
                                .delete(n.id);
                            ref.invalidate(notificationsProvider);
                            ref.invalidate(notificationsUnreadCountProvider);
                          },
                          onTap: (n) async {
                            if (!n.isRead) {
                              await ref
                                  .read(notificationRepoProvider)
                                  .markRead(n.id);
                              ref.invalidate(notificationsProvider);
                              ref.invalidate(
                                  notificationsUnreadCountProvider);
                            }
                          },
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Filter bar: horizontal chips. null = all
// ──────────────────────────────────────────────────────────────

class _FilterBar extends ConsumerWidget {
  final NotificationType? current;
  const _FilterBar({required this.current});

  static const _filters = <(NotificationType?, String, IconData)>[
    (null, 'All', Icons.notifications_outlined),
    (NotificationType.orderUpdate, 'Orders', Icons.local_shipping_outlined),
    (NotificationType.payment, 'Payments', Icons.payments_outlined),
    (
      NotificationType.rentalReminder,
      'Rentals',
      Icons.construction_outlined
    ),
    (NotificationType.promotion, 'Promos', Icons.local_offer_outlined),
    (NotificationType.system, 'System', Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return Container(
      height: 54,
      color: c.surface,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 8),
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final (type, label, icon) = _filters[i];
          final selected = current == type;
          return GestureDetector(
            onTap: () => ref
                .read(notificationFilterProvider.notifier)
                .state = type,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? c.primary : c.primarySoft,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: selected ? c.primary : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  Icon(icon,
                      size: 15,
                      color: selected ? c.textOnPrimary : c.primary),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: AppTextStyles.bodySmall.copyWith(
                      color:
                          selected ? c.textOnPrimary : c.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Single notification tile (dismissible)
// ──────────────────────────────────────────────────────────────

class _NotificationTile extends StatelessWidget {
  final NotificationModel notif;
  final ValueChanged<NotificationModel> onTap;
  final ValueChanged<NotificationModel> onDismissed;

  const _NotificationTile({
    required this.notif,
    required this.onTap,
    required this.onDismissed,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final unread = !notif.isRead;
    final meta = _metaFor(notif.type, context);
    return Dismissible(
      key: ValueKey(notif.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: c.error,
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) => onDismissed(notif),
      child: InkWell(
        onTap: () => onTap(notif),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: unread ? c.primary.withValues(alpha: 0.35) : c.border,
              width: unread ? 1.2 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: meta.bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(meta.icon, color: meta.fg, size: 20),
              ),
              AppSpacing.wMd,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notif.title,
                            style: AppTextStyles.labelLarge.copyWith(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (unread)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: c.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notif.body,
                      style: AppTextStyles.bodySmall
                          .copyWith(color: c.textSecondary),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _relativeTime(notif.createdAt, context),
                      style: AppTextStyles.caption.copyWith(
                        color: c.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Empty + error states
// ──────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 40),
      children: [
        Icon(Icons.notifications_off_outlined,
            size: 72, color: c.textSecondary),
        AppSpacing.gapLg,
        Text(
          context.t('noNotifications'),
          textAlign: TextAlign.center,
          style: AppTextStyles.h3.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: 6),
        Text(
          context.t('noNotificationsHint'),
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMedium.copyWith(color: c.textSecondary),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final Object error;
  final WidgetRef ref;
  const _ErrorState({required this.error, required this.ref});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(40),
      children: [
        Icon(Icons.error_outline, size: 48, color: c.error),
        AppSpacing.gapMd,
        Text('$error',
            textAlign: TextAlign.center,
            style:
                AppTextStyles.bodyMedium.copyWith(color: c.textSecondary)),
        AppSpacing.gapLg,
        OutlinedButton.icon(
          onPressed: () => ref.invalidate(notificationsProvider),
          icon: const Icon(Icons.refresh),
          label: Text(context.t('retry')),
        ),
      ],
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Visual metadata per notification type
// ──────────────────────────────────────────────────────────────

class _Meta {
  final IconData icon;
  final Color bg;
  final Color fg;
  _Meta(this.icon, this.bg, this.fg);
}

_Meta _metaFor(NotificationType t, BuildContext context) {
  final c = context.colors;
  switch (t) {
    case NotificationType.orderUpdate:
      return _Meta(Icons.local_shipping_outlined, c.primarySoft, c.primary);
    case NotificationType.payment:
      return _Meta(Icons.payments_outlined, c.successSoft, c.success);
    case NotificationType.rentalReminder:
      return _Meta(Icons.schedule_outlined, c.warningSoft, c.warning);
    case NotificationType.rentalOverdue:
      return _Meta(Icons.report_gmailerrorred_outlined, c.errorSoft, c.error);
    case NotificationType.review:
      return _Meta(Icons.star_border_rounded, c.warningSoft, c.warning);
    case NotificationType.promotion:
      return _Meta(Icons.local_offer_outlined, c.warningSoft, c.accent);
    case NotificationType.system:
      return _Meta(Icons.settings_outlined, c.primarySoft, c.textSecondary);
    case NotificationType.unknown:
      return _Meta(Icons.notifications_outlined, c.primarySoft, c.textSecondary);
  }
}

String _relativeTime(DateTime t, BuildContext context) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return context.t('justNow');
  if (d.inMinutes < 60) return '${d.inMinutes}${context.t('minAgoShort')}';
  if (d.inHours < 24) return '${d.inHours}${context.t('hourAgoShort')}';
  if (d.inDays < 7) return '${d.inDays}${context.t('dayAgoShort')}';
  return '${t.day}/${t.month}/${t.year}';
}
