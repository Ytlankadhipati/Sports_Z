import 'package:flutter/widgets.dart';

import '../account/presentation/screens/security_screen.dart';
import 'presentation/communication_prefs_screen.dart';
import 'presentation/dashboard_screen.dart';
import 'presentation/data_account_screen.dart';
import 'presentation/delete_account_screen.dart';
import 'presentation/help_support_screen.dart';
import 'presentation/notification_prefs_screen.dart';
import 'settings_screen.dart';

final Map<String, WidgetBuilder> settingsRoutes = {
  '/dashboard': (_) => const DashboardScreen(),
  '/settings': (_) => const SettingsScreen(),
  '/settings/security': (_) => const SecurityScreen(),
  '/settings/notifications': (_) => const NotificationPrefsScreen(),
  '/settings/communication': (_) => const CommunicationPrefsScreen(),
  '/settings/data': (_) => const DataAccountScreen(),
  '/settings/delete-account': (_) => const DeleteAccountScreen(),
  '/help': (_) => const HelpSupportScreen(),
};
