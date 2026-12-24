import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sports_z/features/settings/data/m2_settings_repository.dart';
import 'package:sports_z/features/settings/presentation/communication_prefs_screen.dart';
import 'package:sports_z/features/settings/presentation/dashboard_screen.dart';
import 'package:sports_z/features/settings/presentation/data_account_screen.dart';
import 'package:sports_z/features/settings/presentation/delete_account_screen.dart';
import 'package:sports_z/features/settings/presentation/help_support_screen.dart';
import 'package:sports_z/features/settings/presentation/notification_prefs_screen.dart';

class _FakeM2Adapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    Object payload;
    if (options.path.endsWith('/me/dashboard')) {
      payload = {
        'data': {
          'profile': {
            'display_name': 'Aarav Sharma',
            'sportsz_id': 'SZ-1234-ABCD',
          },
          'stats': {
            'performance_total': 5,
            'active_coach_links': 2,
            'pending_coach_links': 0,
            'upcoming_count': 1,
            'unread_notifications': 3,
          },
          'account_status': {
            'deletion_pending': false,
            'exports_count': 1,
            'open_reports_count': 0,
          },
        },
        'meta': {'request_id': 'r1'},
      };
    } else if (options.path.endsWith('/me/notification-prefs')) {
      payload = {
        'data': const NotificationPrefs().toJson(),
        'meta': {'request_id': 'r2'},
      };
    } else if (options.path.endsWith('/me/data-export')) {
      payload = options.method == 'POST'
          ? {
              'data': {'id': 'exp-123456', 'status': 'queued'},
              'meta': {'request_id': 'r3'},
            }
          : {
              'data': [
                {'id': 'exp-123456', 'status': 'queued'},
              ],
              'meta': {'request_id': 'r4'},
            };
    } else if (options.path.endsWith('/me') && options.method == 'DELETE') {
      payload = {
        'data': {'status': 'scheduled', 'scheduled_for': '2027-01-23T00:00:00Z'},
        'meta': {'request_id': 'r5'},
      };
    } else if (options.path.endsWith('/me/cancel-deletion')) {
      payload = {
        'data': {'status': 'cancelled'},
        'meta': {'request_id': 'r6'},
      };
    } else if (options.path.endsWith('/me/reports')) {
      payload = {
        'data': [
          {
            'id': 'rep-1',
            'category': 'bug',
            'subject': 'App glitch',
            'description': 'Minor layout glitch.',
            'status': 'open',
          },
        ],
        'meta': {'request_id': 'r7'},
      };
    } else {
      payload = {'data': {}, 'meta': {'request_id': 'r0'}};
    }

    return ResponseBody.fromString(
      jsonEncode(payload),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Widget _wrap(Widget child) {
  final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'));
  dio.httpClientAdapter = _FakeM2Adapter();
  return ProviderScope(
    overrides: [
      m2SettingsRepositoryProvider.overrideWithValue(M2SettingsRepository(dio)),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  testWidgets('D01 DashboardScreen renders stats', (tester) async {
    await tester.pumpWidget(_wrap(const DashboardScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Aarav Sharma'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('Data exports: 1'), findsOneWidget);
  });

  testWidgets('N02 NotificationPrefsScreen loads and saves toggles', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const NotificationPrefsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Push notifications'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Save preferences'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Save preferences'));
    await tester.pumpAndSettle();
    expect(find.text('Preferences saved'), findsOneWidget);
  });

  testWidgets('ST04 CommunicationPrefsScreen renders toggles', (tester) async {
    await tester.pumpWidget(_wrap(const CommunicationPrefsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Allow direct messages'), findsOneWidget);
  });

  testWidgets('ST05 DataAccountScreen renders export list', (tester) async {
    await tester.pumpWidget(_wrap(const DataAccountScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Request data export'), findsOneWidget);
    expect(find.text('QUEUED'), findsOneWidget);
  });

  testWidgets('ST06 DeleteAccountScreen schedules and cancels deletion', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const DeleteAccountScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Schedule deletion'));
    await tester.pumpAndSettle();
    expect(find.text('Deletion scheduled'), findsOneWidget);
    await tester.tap(find.text('Cancel deletion'));
    await tester.pumpAndSettle();
    expect(find.text('Permanently delete account'), findsOneWidget);
  });

  testWidgets('HS01 HelpSupportScreen opens FAQs and My reports', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const HelpSupportScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('FAQs'));
    await tester.pumpAndSettle();
    expect(
      find.text('How does SportsZ verification work?'),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('My reports'));
    await tester.pumpAndSettle();
    expect(find.text('App glitch'), findsOneWidget);
  });
}
