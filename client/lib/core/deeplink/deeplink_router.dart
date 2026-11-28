import 'package:flutter/material.dart';

/// Maps a notification deep link (e.g. "/verification/abc", "/applications/xyz")
/// to an in-app route. Register each link prefix here as screens are built;
/// other members' screens plug in through their own routes.dart.
class DeeplinkRouter {
  DeeplinkRouter._();

  /// Prefix -> named route registered in the app router (owned by M1).
  /// Fill these in once route names are agreed.
  static final Map<String, String> _prefixToRoute = {
    '/verification': '/verification',
    '/applications': '/applications',
    '/events': '/events',
    '/connections': '/connections',
    '/messages': '/messages',
  };

  static void open(BuildContext context, String? link) {
    if (link == null || link.isEmpty) return;
    for (final entry in _prefixToRoute.entries) {
      if (link.startsWith(entry.key)) {
        Navigator.of(context).pushNamed(entry.value, arguments: link);
        return;
      }
    }
    // Unknown link: do nothing instead of crashing.
  }
}
