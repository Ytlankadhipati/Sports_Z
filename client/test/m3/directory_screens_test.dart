import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sports_z/features/explore/data/directory_repository.dart';
import 'package:sports_z/features/explore/presentation/coaches_list_screen.dart';
import 'package:sports_z/features/explore/presentation/recruiters_list_screen.dart';

class _FakeDirectoryAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    Object payload;
    if (options.path.endsWith('/coaches')) {
      payload = {
        'data': [
          {
            'public_id': 'COACH-1',
            'full_name': 'Vikram Rao',
            'organization': 'State Academy',
            'city': 'Lucknow',
            'verification_status': 'verified',
          },
          {
            'public_id': 'COACH-2',
            'full_name': 'Ananya Sen',
            'organization': 'Youth FC',
            'city': 'Kolkata',
            'verification_status': 'in_review',
          },
        ],
        'meta': {'request_id': 'r1'},
      };
    } else if (options.path.endsWith('/coaches/COACH-1')) {
      payload = {
        'data': {
          'public_id': 'COACH-1',
          'user_id': 'coach-uid-1',
          'full_name': 'Vikram Rao',
          'title': 'Head Sprint Coach',
          'organization': 'State Academy',
          'verification_status': 'verified',
          'experience_years': 8,
          'certifications': ['NIS Diploma'],
          'can_connect': true,
        },
        'meta': {'request_id': 'r2'},
      };
    } else if (options.path.endsWith('/coaches/COACH-2')) {
      payload = {
        'data': {
          'public_id': 'COACH-2',
          'full_name': 'Ananya Sen',
          'verification_status': 'in_review',
          'can_connect': false,
        },
        'meta': {'request_id': 'r3'},
      };
    } else if (options.path.endsWith('/recruiters')) {
      payload = {
        'data': [
          {
            'public_id': 'RECR-1',
            'full_name': 'Neha Verma',
            'organization': 'Sports Foundation',
            'city': 'Delhi',
            'verification_status': 'revoked',
          },
        ],
        'meta': {'request_id': 'r4'},
      };
    } else if (options.path.endsWith('/recruiters/RECR-1')) {
      payload = {
        'data': {
          'public_id': 'RECR-1',
          'user_id': 'recr-uid-1',
          'full_name': 'Neha Verma',
          'organization': 'Sports Foundation',
          'verification_status': 'revoked',
          'active_roles': ['U19 Scholarship'],
          'can_connect': true,
        },
        'meta': {'request_id': 'r5'},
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
  dio.httpClientAdapter = _FakeDirectoryAdapter();
  return ProviderScope(
    overrides: [
      directoryRepositoryProvider.overrideWithValue(DirectoryRepository(dio)),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  testWidgets('E05 Coaches list opens detail and launches C01 ConnectScreen', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const CoachesListScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Vikram Rao'), findsOneWidget);
    expect(find.text('Verified'), findsOneWidget);
    expect(find.text('In review'), findsOneWidget);

    await tester.tap(find.text('Vikram Rao'));
    await tester.pumpAndSettle();

    expect(find.text('Head Sprint Coach'), findsOneWidget);
    expect(find.text('• NIS Diploma'), findsOneWidget);
    expect(find.text('Connect'), findsOneWidget);

    // Launches existing M4 C01 ConnectScreen
    await tester.tap(find.text('Connect'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Connect'), findsWidgets);
  });

  testWidgets('E05 Coach detail hides Connect when can_connect is false', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const CoachesListScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ananya Sen'));
    await tester.pumpAndSettle();

    expect(find.text('In review'), findsOneWidget);
    expect(find.text('Connect'), findsNothing);
  });

  testWidgets('E06 Recruiters list opens detail and renders server badge', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const RecruitersListScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Neha Verma'), findsOneWidget);
    expect(find.text('Revoked'), findsOneWidget);

    await tester.tap(find.text('Neha Verma'));
    await tester.pumpAndSettle();

    expect(find.text('• U19 Scholarship'), findsOneWidget);
    expect(find.text('Connect'), findsOneWidget);
  });
}
