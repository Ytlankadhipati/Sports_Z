import 'package:flutter/material.dart';

import '../../features/auth/data/datasources/auth_service.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/widgets/logout_dialog.dart';
import '../network/dio_client.dart';

/// Maps a notification deep link or in-app shortcut (e.g. "/performance",
/// "/verification/abc", "/sportsz-id") to an in-app named route.
class DeeplinkRouter {
  DeeplinkRouter._();

  static final Map<String, String> _prefixToRoute = {
    '/home': '/home',
    '/dashboard': '/dashboard',
    '/performance': '/performance',
    '/achievements': '/achievements',
    '/media': '/media',
    '/documents': '/documents',
    '/verification': '/verification',
    '/sportsz-id': '/sportsz-id',
    '/coach-links': '/coach-links',
    '/connections': '/connections',
    '/messages': '/messages',
    '/events': '/events',
    '/explore': '/explore',
    '/coaches': '/coaches',
    '/recruiters': '/recruiters',
    '/opportunities': '/opportunities',
    '/saved': '/saved',
    '/applications': '/applications',
    '/recognition': '/recognition',
    '/notifications': '/notifications',
    '/settings/account': '/settings/account',
    '/settings/security': '/settings/security',
    '/settings/communication': '/settings/communication',
    '/settings/data': '/settings/data',
    '/settings/delete-account': '/settings/delete-account',
    '/settings/notifications': '/settings/notifications',
    '/help': '/help',
    '/settings': '/settings',
  };

  static Future<void> open(BuildContext context, String? link) async {
    if (link == null || link.isEmpty) return;
    if (link == '/logout') {
      await _handleLogout(context);
      return;
    }
    for (final entry in _prefixToRoute.entries) {
      if (link.startsWith(entry.key)) {
        Navigator.of(context).pushNamed(entry.value, arguments: link);
        return;
      }
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Screen coming soon ($link)')));
  }

  static Future<void> _handleLogout(BuildContext context) async {
    final confirmed = await showLogoutDialog(context);
    if (!confirmed || !context.mounted) return;
    try {
      await DioClient.instance.dio
          .post<void>('/auth/logout')
          .timeout(const Duration(seconds: 3));
    } catch (_) {
      // Local sign-out must always succeed even if offline or token expired.
    }
    await AuthService().logout();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }
}
