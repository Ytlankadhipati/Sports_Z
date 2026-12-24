import 'package:flutter/material.dart';

import '../../../core/deeplink/deeplink_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/design_system/settings_row.dart';

/// H02 Add sheet: shortcuts to P10 / P14 / P18 (owned by M5).
Future<void> showAddSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) {
      void go(String link) {
        Navigator.of(sheetContext).pop();
        DeeplinkRouter.open(context, link);
      }

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.l,
            0,
            AppSpacing.l,
            AppSpacing.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add to your record', style: AppText.h3),
              const SizedBox(height: AppSpacing.xs),
              Text('Choose what you want to add.', style: AppText.bodySmall),
              const SizedBox(height: AppSpacing.m),
              SettingsRow(
                icon: Icons.speed_outlined,
                title: 'Add performance',
                subtitle: 'Log a result or measurement',
                onTap: () => go('/performance/new'),
              ),
              const Divider(),
              SettingsRow(
                icon: Icons.emoji_events_outlined,
                title: 'Add achievement',
                subtitle: 'Record a medal, title or award',
                onTap: () => go('/achievements/new'),
              ),
              const Divider(),
              SettingsRow(
                icon: Icons.video_library_outlined,
                title: 'Upload media',
                subtitle: 'Add a photo or video',
                onTap: () => go('/media/upload'),
              ),
            ],
          ),
        ),
      );
    },
  );
}
