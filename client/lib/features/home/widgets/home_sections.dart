import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/deeplink/deeplink_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/design_system/app_button.dart';
import '../../../shared/design_system/app_card.dart';
import '../../../shared/design_system/verification_badge.dart';
import '../models/home_data.dart';

final _date = DateFormat('d MMM yyyy');

/// Shown in place of a section whose data source failed.
class SectionUnavailable extends StatelessWidget {
  final String title;
  final VoidCallback onRetry;
  const SectionUnavailable({
    super.key,
    required this.title,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) => AppCard(
    child: Row(
      children: [
        const Icon(
          Icons.cloud_off_outlined,
          size: 24,
          color: AppColors.textMuted,
        ),
        const SizedBox(width: AppSpacing.m),
        Expanded(
          child: Text(
            "Couldn't load $title right now.",
            style: AppText.bodySmall,
          ),
        ),
        AppButton(
          'Retry',
          variant: AppButtonVariant.tertiary,
          expand: false,
          onPressed: onRetry,
        ),
      ],
    ),
  );
}

class HomeHeader extends StatelessWidget {
  final HomeProfile? profile;
  final int? unread;
  final VoidCallback onBell;
  final VoidCallback onSettings;

  const HomeHeader({
    super.key,
    required this.profile,
    required this.unread,
    required this.onBell,
    required this.onSettings,
  });

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final photo = profile?.photoUrl;

    return Row(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: AppColors.lightGold,
          backgroundImage: photo == null ? null : NetworkImage(photo),
          child: photo == null
              ? const Icon(Icons.person, color: AppColors.gold, size: 24)
              : null,
        ),
        const SizedBox(width: AppSpacing.m),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_greeting, style: AppText.bodySmall),
              Text(
                profile?.displayName ?? 'Athlete',
                style: AppText.h2,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Notifications',
          onPressed: onBell,
          icon: Badge(
            isLabelVisible: (unread ?? 0) > 0,
            label: Text('${unread ?? 0}'),
            backgroundColor: AppColors.gold,
            child: const Icon(Icons.notifications_none, size: 28),
          ),
        ),
        IconButton(
          tooltip: 'Settings',
          onPressed: onSettings,
          icon: const Icon(Icons.settings_outlined, size: 26),
        ),
      ],
    );
  }
}

class SportszIdCard extends StatelessWidget {
  final HomeProfile profile;
  const SportszIdCard(this.profile, {super.key});

  @override
  Widget build(BuildContext context) => AppCard(
    color: AppColors.lightGold,
    onTap: () => DeeplinkRouter.open(context, '/sportsz-id'),
    child: Row(
      children: [
        const Icon(Icons.badge_outlined, size: 32, color: AppColors.gold),
        const SizedBox(width: AppSpacing.m),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SportsZ ID', style: AppText.bodySmall),
              Text(
                profile.sportszId,
                style: AppText.h3.copyWith(color: AppColors.deepGold),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        VerificationBadge(profile.verification),
      ],
    ),
  );
}

class StatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final VoidCallback onTap;
  const StatTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    padding: const EdgeInsets.all(AppSpacing.m),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.gold),
        const SizedBox(height: AppSpacing.s),
        Text(value, style: AppText.statistic),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(label, style: AppText.bodySmall),
        ),
      ],
    ),
  );
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  const SectionTitle(this.title, {super.key, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(title, style: AppText.h4)),
      if (actionLabel != null)
        AppButton(
          actionLabel!,
          variant: AppButtonVariant.tertiary,
          expand: false,
          onPressed: onAction,
        ),
    ],
  );
}

class PerformanceRow extends StatelessWidget {
  final HomePerformanceItem item;
  const PerformanceRow(this.item, {super.key});

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: () => DeeplinkRouter.open(context, '/performance/${item.id}'),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.metric, style: AppText.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              Text(
                [
                  if (item.sport.isNotEmpty) item.sport,
                  if (item.recordedAt != null)
                    _date.format(item.recordedAt!.toLocal()),
                ].join('  •  '),
                style: AppText.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.m),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(item.value, style: AppText.h4),
            const SizedBox(height: AppSpacing.xs),
            VerificationBadge(item.verification),
          ],
        ),
      ],
    ),
  );
}

class UpcomingRow extends StatelessWidget {
  final HomeUpcomingItem item;
  const UpcomingRow(this.item, {super.key});

  @override
  Widget build(BuildContext context) {
    final link = item.isEvent
        ? '/events/${item.id}'
        : '/opportunities/${item.id}';
    return AppCard(
      onTap: () => DeeplinkRouter.open(context, link),
      child: Row(
        children: [
          Icon(
            item.isEvent ? Icons.event_outlined : Icons.work_outline,
            size: 24,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: AppSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, style: AppText.labelLarge),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  [
                    item.isEvent ? 'Event' : 'Opportunity',
                    if (item.startsAt != null)
                      _date.format(item.startsAt!.toLocal()),
                    if (item.location != null) item.location!,
                  ].join('  •  '),
                  style: AppText.bodySmall,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textMuted),
        ],
      ),
    );
  }
}
