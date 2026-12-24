import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sports_z/core/deeplink/deeplink_router.dart';
import 'package:sports_z/features/notifications/notifications_repository.dart';
import 'package:sports_z/features/notifications/notifications_screen.dart';

class _NotFoundAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString('{"error":{"code":"NOT_FOUND"}}', 404);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  testWidgets('NotificationsScreen shows clean empty state when API 404s', (
    tester,
  ) async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/v1'));
    dio.httpClientAdapter = _NotFoundAdapter();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationsRepositoryProvider.overrideWithValue(
            NotificationsRepository(dio),
          ),
        ],
        child: const MaterialApp(home: NotificationsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No notifications yet'), findsOneWidget);
  });

  testWidgets('DeeplinkRouter opens /saved route', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        routes: {'/saved': (_) => const Scaffold(body: Text('Saved Target'))},
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => DeeplinkRouter.open(context, '/saved'),
            child: const Text('Go Saved'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Go Saved'));
    await tester.pumpAndSettle();

    expect(find.text('Saved Target'), findsOneWidget);
  });
}
