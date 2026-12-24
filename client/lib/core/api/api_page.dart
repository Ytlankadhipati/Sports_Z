import 'package:dio/dio.dart';

/// Success envelope: {data, meta:{next_cursor, request_id}}.
/// The HTTP client itself is M1's DioClient (DioClient.instance.dio); M2 does
/// not ship a second client.
class ApiPage<T> {
  final T data;
  final String? nextCursor;
  ApiPage(this.data, this.nextCursor);

  static ApiPage<dynamic> fromResponse(Response r) {
    final body = r.data;
    if (body is! Map) return ApiPage<dynamic>(null, null);
    final meta = body['meta'];
    return ApiPage<dynamic>(
        body['data'], meta is Map ? meta['next_cursor'] as String? : null);
  }
}
