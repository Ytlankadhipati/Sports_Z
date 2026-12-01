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
        return HomeData.fromJson(_mock);
      }
      rethrow;
    }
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
