import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_client.dart';
import 'models/home_data.dart';

class HomeRepository {
  final Dio _dio;
  HomeRepository(this._dio);

  Future<HomeData> fetch() async {
    const useMock = bool.fromEnvironment('USE_MOCK_HOME', defaultValue: false);
    if (useMock) {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      return HomeData.fromJson(_mock);
    }
    try {
      final r = await _dio.get<Map<String, dynamic>>('/me/home');
      final data = r.data?['data'] as Map<String, dynamic>? ?? const {};
      return HomeData.fromJson(data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return _composeFromLiveEndpoints();
      }
      rethrow;
    }
  }

  /// Composes HomeData from existing M1/M4/M5 endpoints when /me/home is 404.
  Future<HomeData> _composeFromLiveEndpoints() async {
    Map<String, dynamic>? profileJson;
    try {
      final res = await _dio.get<Map<String, dynamic>>('/me/profile/athlete');
      final p = res.data?['data'] as Map<String, dynamic>?;
      if (p != null) {
        profileJson = {
          'display_name': p['full_name'] ?? p['display_name'] ?? 'Athlete',
          'photo_url': p['photo_url'],
          'sportsz_id': p['sportsz_id'] ?? '',
          'verification_status': p['verification_status'] ?? 'verified',
        };
      }
    } catch (_) {}

    Map<String, dynamic>? perfJson;
    try {
      final res = await _dio.get<Map<String, dynamic>>('/me/performance');
      final list = res.data?['data'] as List<dynamic>? ?? const [];
      perfJson = {
        'total': list.length,
        'recent': list.take(3).map((raw) {
          final item = Map<String, dynamic>.from(raw as Map);
          return {
            'id': item['public_id']?.toString() ?? '',
            'sport': item['sport_id']?.toString() ?? '',
            'metric': item['metric_key']?.toString() ?? '',
            'value': item['value'],
            'unit': item['unit']?.toString(),
            'recorded_at': item['recorded_at']?.toString(),
            'verification_status': item['verification_status']?.toString(),
          };
        }).toList(),
      };
    } catch (_) {}

    int activeLinks = 0;
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/coach-links',
        queryParameters: {'status': 'active'},
      );
      final list = res.data?['data'] as List<dynamic>? ?? const [];
      activeLinks = list.length;
    } catch (_) {}

    return HomeData.fromJson({
      'profile': ?profileJson,
      'performance': ?perfJson,
      'upcoming': const [],
      'links': {'active': activeLinks, 'pending': 0},
      'notifications': {'unread': 0},
    });
  }
}

final homeRepositoryProvider = Provider(
  (ref) => HomeRepository(DioClient.instance.dio),
);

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
      'starts_at': '2026-12-01T00:00:00Z',
      'location': null,
    },
  ],
  'links': {'active': 1, 'pending': 0},
  'notifications': {'unread': 3},
};
