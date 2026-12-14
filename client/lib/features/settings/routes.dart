import 'package:flutter/widgets.dart';

import 'settings_placeholder_screen.dart';
import 'settings_screen.dart';

final Map<String, WidgetBuilder> settingsRoutes = {
  '/settings': (_) => const SettingsScreen(),
  '/settings/security': (_) => const SettingsPlaceholderScreen(
    title: 'Security',
    description: 'Sign-in methods and active devices will appear here.',
  ),
  '/settings/communication': (_) => const SettingsPlaceholderScreen(
    title: 'Communication',
    description: 'Messaging and contact preferences will appear here.',
  ),
  '/settings/data': (_) => const SettingsPlaceholderScreen(
    title: 'Data & account',
    description: 'Data export and account history options will appear here.',
  ),
  '/settings/delete-account': (_) => const SettingsPlaceholderScreen(
    title: 'Delete account',
    description: 'Account deletion flow will appear here.',
  ),
  '/help': (_) => const SettingsPlaceholderScreen(
    title: 'Help & Support',
    description: 'FAQs and problem reporting will appear here.',
  ),
};
