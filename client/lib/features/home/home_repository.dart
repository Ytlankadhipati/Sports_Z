import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_client.dart';
import 'models/home_data.dart';

class HomeRepository {
  final ApiClient _api;
  HomeRepository(this._api);

  Future<HomeData> fetch() async {
    // DEV ONLY: set USE_MOCK_HOME=true in .env to preview the UI before the
    // backend exists. Remove this branch before merging to develop.
    if (dotenv.env['USE_MOCK_HOME'] == 'true') {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      return HomeData.fromJson(_mock);
    }
    final page = await _api.get('/me/home');
    return HomeData.fromJson(page.data as Map<String, dynamic>);
  }
}

final homeRepositoryProvider =
    Provider((ref) => HomeRepository(ref.read(apiClientProvider)));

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
