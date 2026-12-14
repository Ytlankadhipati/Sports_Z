import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/deeplink/deeplink_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/design_system/app_button.dart';
import '../../shared/design_system/app_card.dart';
import '../../shared/widgets/state_views.dart';
import 'models/notification_item.dart';
import 'notifications_controller.dart';

/// N01 Notifications
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(notificationsProvider);
    final controller = ref.read(notificationsProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if ((async.valueOrNull?.unread ?? 0) > 0)
            AppButton(
              'Mark all read',
              variant: AppButtonVariant.tertiary,
              expand: false,
              onPressed: controller.markAllRead,
            ),
        ],
      ),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e, onRetry: controller.refresh),
        data: (s) {
          if (s.items.isEmpty) {
            return const EmptyView(
              icon: Icons.notifications_none,
              title: 'No notifications yet',
              message: 'Updates about your verification, applications and events will appear here.',
            );
          }
          return RefreshIndicator(
            color: AppColors.gold,
            onRefresh: controller.refresh,
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.metrics.pixels > n.metrics.maxScrollExtent - 200) {
                  controller.loadMore();
                }
                return false;
              },
              child: ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.l),
                itemCount: s.items.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.m),
                itemBuilder: (context, i) {
                  final n = s.items[i];
                  return _NotificationTile(
                    item: n,
                    onTap: () {
                      if (!n.read) controller.markRead(n.id);
                      DeeplinkRouter.open(context, n.deepLink);
                    },
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final NotificationItem item;
  final VoidCallback onTap;
  const _NotificationTile({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      color: item.read ? AppColors.surface : AppColors.lightGold,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.notifications_outlined,
            size: 24,
            color: item.read ? AppColors.textMuted : AppColors.gold,
          ),
          const SizedBox(width: AppSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: item.read ? AppText.labelLarge : AppText.h4,
                ),
                if (item.body.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(item.body, style: AppText.bodySmall),
                ],
                const SizedBox(height: AppSpacing.s),
                Text(
                  DateFormat('d MMM, h:mm a').format(item.createdAt.toLocal()),
                  style: AppText.labelSmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (!item.read)
            const Padding(
              padding: EdgeInsets.only(left: AppSpacing.s, top: 6),
              child: CircleAvatar(radius: 4, backgroundColor: AppColors.gold),
            ),
        ],
      ),
    );
  }
}
