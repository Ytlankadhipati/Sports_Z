import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/dio_client.dart';
import 'models/notification_item.dart';

class NotificationsPage {
  final List<NotificationItem> data;
  final String? nextCursor;
  const NotificationsPage(this.data, this.nextCursor);
}

class NotificationsRepository {
  final Dio _dio;
  NotificationsRepository(this._dio);

  Future<NotificationsPage> list({String? cursor}) async {
    try {
      final r = await _dio.get<Map<String, dynamic>>(
        '/me/notifications',
        queryParameters: {'cursor': ?cursor},
      );
      final body = r.data ?? const <String, dynamic>{};
      final raw = body['data'] as List? ?? const [];
      final items = raw
          .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
          .toList();
      final meta = body['meta'] as Map<String, dynamic>?;
      return NotificationsPage(items, meta?['next_cursor'] as String?);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return const NotificationsPage([], null);
      }
      rethrow;
    }
  }

  Future<void> markRead(String id) =>
      _dio.patch<void>('/me/notifications/$id/read');

  Future<void> markAllRead() =>
      _dio.patch<void>('/me/notifications/read-all');
}

final notificationsRepositoryProvider = Provider(
  (ref) => NotificationsRepository(DioClient.instance.dio),
);
