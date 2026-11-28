import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Error thrown for every failed API call (envelope: {error:{code,message,...}}).
class ApiException implements Exception {
  final int? status;
  final String code;
  final String message;
  final String? requestId;
  ApiException(
      {this.status, required this.code, required this.message, this.requestId});

  @override
  String toString() => 'ApiException($status, $code, $message)';
}

/// Success envelope: {data, meta:{next_cursor, request_id}}
class ApiPage<T> {
  final T data;
  final String? nextCursor;
  ApiPage(this.data, this.nextCursor);
}

class ApiClient {
  final Dio _dio;

  ApiClient()
      : _dio = Dio(BaseOptions(
          baseUrl: '${dotenv.env['API_BASE_URL']}/v1',
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 20),
        )) {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await FirebaseAuth.instance.currentUser?.getIdToken();
        if (token != null) options.headers['Authorization'] = 'Bearer $token';
        handler.next(options);
      },
      onError: (e, handler) {
        final body = e.response?.data;
        final err = body is Map ? body['error'] : null;
        handler.reject(DioException(
          requestOptions: e.requestOptions,
          response: e.response,
          error: ApiException(
            status: e.response?.statusCode,
            code: err?['code'] ?? 'network_error',
            message: err?['message'] ?? 'Could not reach the server',
            requestId: err?['request_id'],
          ),
        ));
      },
    ));
  }

  Future<ApiPage<dynamic>> get(String path,
      {Map<String, dynamic>? query}) async {
    final r = await _call(() => _dio.get(path, queryParameters: query));
    return ApiPage(r.data['data'], r.data['meta']?['next_cursor']);
  }

  Future<dynamic> send(String method, String path, {Object? body}) async {
    final r = await _call(
        () => _dio.request(path, data: body, options: Options(method: method)));
    return r.data is Map ? r.data['data'] : null;
  }

  Future<Response> _call(Future<Response> Function() fn) async {
    try {
      return await fn();
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      throw ApiException(code: 'network_error', message: 'Could not reach the server');
    }
  }
}

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());
