import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_page.dart';
import '../../core/network/dio_client.dart';
import 'models/notification_item.dart';

/// Paths are relative to DioClient's baseUrl. If that baseUrl does not already
/// end in /v1, change [_prefix] to '/v1'.
const _prefix = '';

class NotificationsRepository {
  final Dio _dio;
  NotificationsRepository([Dio? dio]) : _dio = dio ?? DioClient.instance.dio;

  Future<ApiPage<List<NotificationItem>>> list({String? cursor}) async {
    try {
      final r = await _dio.get(
        '$_prefix/me/notifications',
        queryParameters: {'cursor': ?cursor},
      );
      final p = ApiPage.fromResponse(r);
      final items = ((p.data as List?) ?? const [])
          .map(
            (e) => NotificationItem.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
      return ApiPage(items, p.nextCursor);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return ApiPage(const [], null);
      }
      rethrow;
    }
  }

  Future<void> markRead(String id) async {
    await _dio.patch('$_prefix/me/notifications/$id/read');
  }

  Future<void> markAllRead() async {
    await _dio.patch('$_prefix/me/notifications/read-all');
  }
}

final notificationsRepositoryProvider =
    Provider((ref) => NotificationsRepository());
