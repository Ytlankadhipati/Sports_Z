import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sports_z/features/applications/presentation/applications_screen.dart';
import 'package:sports_z/features/explore/presentation/explore_search_screen.dart';
import 'package:sports_z/features/m3_completion/m3_completion_repository.dart';
import 'package:sports_z/features/recognition/presentation/recognition_screen.dart';

class _FakeM3Adapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    Object payload;
    if (options.path.endsWith('/me/applications')) {
      payload = {
        'data': [
          {
            'id': 'app-1',
            'opportunity_id': 'opp-1',
            'opportunity_title': 'State Scholarship',
            'status': 'submitted',
          },
        ],
        'meta': {'request_id': 'r1'},
      };
    } else if (options.path.endsWith('/withdraw')) {
      payload = {
        'data': {
          'id': 'app-1',
          'opportunity_id': 'opp-1',
          'opportunity_title': 'State Scholarship',
          'status': 'withdrawn',
        },
        'meta': {'request_id': 'r2'},
      };
    } else if (options.path.endsWith('/explore/search')) {
      payload = {
        'data': [
          {
            'id': 'e1',
            'type': 'event',
            'title': 'State Trials',
            'subtitle': 'Lucknow',
          },
        ],
        'meta': {'request_id': 'r3'},
      };
    } else if (options.path.endsWith('/me/recognition')) {
      payload = {
        'data': [
          {
            'id': 'rec-1',
            'title': 'Gold Medal 100m',
            'category': 'award',
            'issuer': 'UP Athletics',
          },
        ],
        'meta': {'request_id': 'r4'},
      };
    } else {
      payload = {'data': [], 'meta': {'request_id': 'r0'}};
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
  dio.httpClientAdapter = _FakeM3Adapter();
  return ProviderScope(
    overrides: [
      m3CompletionRepositoryProvider.overrideWithValue(
        M3CompletionRepository(dio),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  testWidgets('AP01 ApplicationsScreen lists and withdraws', (tester) async {
    await tester.pumpWidget(_wrap(const ApplicationsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('State Scholarship'), findsOneWidget);
    await tester.tap(find.text('Withdraw'));
    await tester.pumpAndSettle();
    expect(find.text('Application withdrawn'), findsOneWidget);
  });

  testWidgets('E01 ExploreSearchScreen renders search results', (tester) async {
    await tester.pumpWidget(_wrap(const ExploreSearchScreen()));
    await tester.pumpAndSettle();
    expect(find.text('State Trials'), findsOneWidget);
  });

  testWidgets('P24 RecognitionScreen renders awards', (tester) async {
    await tester.pumpWidget(_wrap(const RecognitionScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Gold Medal 100m'), findsOneWidget);
  });
}
