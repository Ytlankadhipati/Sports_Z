import 'package:flutter/material.dart';

import '../../core/deeplink/deeplink_router.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/design_system/app_card.dart';
import '../../shared/design_system/settings_row.dart';

/// ST01 Settings: a hub only. It stores nothing and calls no API.
/// Each row opens a screen owned by someone else or built later:
///   ST02 Account / ST03 Security  -> M1
///   N02 Notification preferences  -> M2
///   ST04 Communication, ST05 Data & account, ST06 Delete account -> M2
///   HS01 Help & Support           -> M2
///   X01 Logout dialog             -> M1
/// Navigation goes through DeeplinkRouter so nothing here imports another
/// feature's folder.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.l),
        children: [
          _Group(
            title: 'Account',
            rows: [
              _link(
                context,
                Icons.person_outline,
                'Account',
                'Name, email and phone',
                '/settings/account',
              ),
              _link(
                context,
                Icons.lock_outline,
                'Security',
                'Sign-in methods and devices',
                '/settings/security',
              ),
            ],
          ),
          _Group(
            title: 'Preferences',
            rows: [
              _link(
                context,
                Icons.notifications_none,
                'Notifications',
                'Choose what you are notified about',
                '/settings/notifications',
              ),
              _link(
                context,
                Icons.chat_bubble_outline,
                'Communication',
                'Who can contact you',
                '/settings/communication',
              ),
            ],
          ),
          _Group(
            title: 'Data',
            rows: [
              _link(
                context,
                Icons.download_outlined,
                'Data & account',
                'Export your data',
                '/settings/data',
              ),
            ],
          ),
          _Group(
            title: 'Support',
            rows: [
              _link(
                context,
                Icons.help_outline,
                'Help & Support',
                'FAQs and reporting a problem',
                '/help',
              ),
            ],
          ),
          _Group(
            title: 'Session',
            rows: [
              _link(context, Icons.logout, 'Log out', null, '/logout'),
              _link(
                context,
                Icons.delete_outline,
                'Delete account',
                'Permanently remove your account',
                '/settings/delete-account',
                destructive: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _link(
    BuildContext context,
    IconData icon,
    String title,
    String? subtitle,
    String link, {
    bool destructive = false,
  }) => SettingsRow(
    icon: icon,
    title: title,
    subtitle: subtitle,
    destructive: destructive,
    onTap: () => DeeplinkRouter.open(context, link),
  );
}

class _Group extends StatelessWidget {
  final String title;
  final List<Widget> rows;
  const _Group({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) const Divider(),
                rows[i],
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
