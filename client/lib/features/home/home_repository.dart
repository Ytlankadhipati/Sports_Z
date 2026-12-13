import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_page.dart';
import '../../core/network/dio_client.dart';
import 'models/home_data.dart';

/// Paths are relative to DioClient's baseUrl. If that baseUrl does not already
/// end in /v1, change [_prefix] to '/v1'.
const _prefix = '';

class HomeRepository {
  final Dio _dio;
  HomeRepository([Dio? dio]) : _dio = dio ?? DioClient.instance.dio;

  Future<HomeData> fetch() async {
    // DEV ONLY: Enable mock data with --dart-define=USE_MOCK_HOME=true.
    if (const bool.fromEnvironment('USE_MOCK_HOME')) {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      return HomeData.fromJson(_mock);
    }
    final r = await _dio.get('$_prefix/me/home');
    final page = ApiPage.fromResponse(r);
    return HomeData.fromJson(Map<String, dynamic>.from(page.data as Map));
  }
}

final homeRepositoryProvider = Provider((ref) => HomeRepository());

final _mock = <String, dynamic>{
  'profile': {
    'display_name': 'Aarav Sharma',
    'photo_url': null,
    'sportsz_id': 'SZ-4K7P-92X',
    'verification_status': 'verified',
  },
  'performance': {
    'total': 8,
    'recent': [
      {
        'id': 'p1',
        'sport': 'Athletics',
        'metric': '100m sprint',
        'value': 11.2,
        'unit': 's',
        'recorded_at': '2026-10-28T09:00:00Z',
        'verification_status': 'verified',
      },
      {
        'id': 'p2',
        'sport': 'Athletics',
        'metric': 'Long jump',
        'value': 6.4,
        'unit': 'm',
        'recorded_at': '2026-10-20T09:00:00Z',
        'verification_status': 'pending',
      },
    ],
  },
  'upcoming': [
    {
      'id': 'e1',
      'kind': 'event',
      'title': 'State Athletics Trials',
      'starts_at': '2026-11-22T06:30:00Z',
      'location': 'Lucknow',
    },
    {
      'id': 'o1',
      'kind': 'opportunity',
      'title': 'Academy scholarship intake',
      'deadline': '2026-12-01T00:00:00Z',
      'location': null,
    },
  ],
  'links': {'active': 1, 'pending': 0},
  'notifications': {'unread': 3},
};
