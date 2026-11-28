import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_client.dart';
import 'models/notification_item.dart';

class NotificationsRepository {
  final ApiClient _api;
  NotificationsRepository(this._api);

  Future<ApiPage<List<NotificationItem>>> list({String? cursor}) async {
    final p = await _api.get('/me/notifications',
        query: {if (cursor != null) 'cursor': cursor});
    final items = (p.data as List)
        .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
        .toList();
    return ApiPage(items, p.nextCursor);
  }

  Future<void> markRead(String id) =>
      _api.send('PATCH', '/me/notifications/$id/read');

  Future<void> markAllRead() =>
      _api.send('PATCH', '/me/notifications/read-all');
}

final notificationsRepositoryProvider = Provider(
    (ref) => NotificationsRepository(ref.read(apiClientProvider)));
