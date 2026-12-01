import 'package:flutter/widgets.dart';
import 'settings_screen.dart';

/// Registered by M1's router (one line): ...settingsRoutes
const settingsRoutePath = '/settings';

final Map<String, WidgetBuilder> settingsRoutes = {
  settingsRoutePath: (_) => const SettingsScreen(),
};
