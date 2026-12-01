import 'package:flutter/material.dart';

/// Maps a notification deep link or in-app shortcut (e.g. "/performance",
/// "/verification/abc", "/sportsz-id") to an in-app named route.
class DeeplinkRouter {
  DeeplinkRouter._();

  static final Map<String, String> _prefixToRoute = {
    '/home': '/home',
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
    '/opportunities': '/opportunities',
    '/applications': '/opportunities',
    '/notifications': '/notifications',
    '/settings/account': '/settings/account',
    '/settings/notifications': '/notifications',
    '/settings': '/settings',
  };

  static void open(BuildContext context, String? link) {
    if (link == null || link.isEmpty) return;
    for (final entry in _prefixToRoute.entries) {
      if (link.startsWith(entry.key)) {
        Navigator.of(context).pushNamed(entry.value, arguments: link);
        return;
      }
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Screen coming soon ($link)')),
    );
  }
}
