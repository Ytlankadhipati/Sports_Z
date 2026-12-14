import 'package:flutter/widgets.dart';

import 'notifications_screen.dart';

const notificationsRoutePath = '/notifications';

final Map<String, WidgetBuilder> notificationsRoutes = {
  notificationsRoutePath: (_) => const NotificationsScreen(),
};
