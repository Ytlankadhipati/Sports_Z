import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/network/dio_client.dart';

/// M5 API adapter. All requests use the shared authenticated Dio client.
class M5Repository {
  M5Repository({Dio? dio}) : _dio = dio ?? demoDio ?? DioClient.instance.dio;
  static Dio? demoDio;
  final Dio _dio;

  Future<dynamic> _get(String path, [Map<String, dynamic>? query]) async =>
      (await _dio.get(path, queryParameters: query)).data['data'];

  Future<dynamic> _post(String path, Map<String, dynamic> body) async =>
      (await _dio.post(path, data: body)).data['data'];

  Future<dynamic> _patch(String path, Map<String, dynamic> body) async =>
      (await _dio.patch(path, data: body)).data['data'];

  Future<void> _delete(String path) async {
    await _dio.delete(path);
  }

  Future<List<dynamic>> performance({String? metricKey}) async =>
      List<dynamic>.from(
        await _get(
          '/me/performance',
          metricKey != null ? {'metric_key': metricKey} : null,
        ),
      );

  Future<dynamic> addPerformance(Map<String, dynamic> body) =>
      _post('/performance', body);

  Future<dynamic> updatePerformance(String id, Map<String, dynamic> body) =>
      _patch('/performance/$id', body);

  Future<void> deletePerformance(String id) => _delete('/performance/$id');

  Future<List<dynamic>> metricBests({String? sportId}) async =>
      List<dynamic>.from(
        await _get(
          '/me/metric-bests',
          sportId != null ? {'sport_id': sportId} : null,
        ),
      );

  Future<List<dynamic>> achievements() async =>
      List<dynamic>.from(await _get('/me/achievements'));

  Future<dynamic> addAchievement(Map<String, dynamic> body) =>
      _post('/achievements', body);

  Future<dynamic> updateAchievement(String id, Map<String, dynamic> body) =>
      _patch('/achievements/$id', body);

  Future<void> deleteAchievement(String id) => _delete('/achievements/$id');

  Future<List<dynamic>> media() async =>
      List<dynamic>.from(await _get('/me/media'));

  Future<void> deleteMedia(String id) => deleteAsset('media', id);

  Future<List<dynamic>> documents() async =>
      List<dynamic>.from(await _get('/me/documents'));

  Future<void> deleteDocument(String id) => deleteAsset('documents', id);

  Future<List<dynamic>> verification() async =>
      List<dynamic>.from(await _get('/me/verification'));

  Future<dynamic> requestVerification(Map<String, dynamic> body) =>
      _post('/verification', body);

  Future<dynamic> resubmitVerification(
    String id, [
    Map<String, dynamic> body = const {},
  ]) => _post('/me/verification/$id/resubmit', body);

  Future<Map<String, dynamic>> detail(String kind, String id) async =>
      Map<String, dynamic>.from(
        await _get('${kind == 'verification' ? '/me/verification' : '/$kind'}/$id'),
      );

  Future<dynamic> editAsset(
    String kind,
    String id,
    Map<String, dynamic> body,
  ) => _patch('/$kind/$id', body);

  Future<void> deleteAsset(String kind, String id) => _delete('/$kind/$id');

  String absolute(String path) =>
      Uri.parse(_dio.options.baseUrl).resolve(path).toString();

  Future<String> assetUrl(String kind, String id) async {
    final result = await _get(
      '/$kind/$id/${kind == 'media' ? 'playback-url' : 'url'}',
    );
    return absolute(result['url'] as String);
  }

  Future<Map<String, dynamic>> createUpload({
    required bool document,
    required String filename,
    required String contentType,
    required int sizeBytes,
  }) async => Map<String, dynamic>.from(
    await _post('/${document ? 'documents' : 'media'}/upload-url', {
      'filename': filename,
      'content_type': contentType,
      'size_bytes': sizeBytes,
      'purpose': document ? 'athlete_document' : 'evidence',
    }),
  );

  Future<dynamic> confirmUpload({
    required bool document,
    required String uploadId,
  }) async => (await _dio.post(
    '/${document ? 'documents' : 'media'}/$uploadId/confirm',
    data: {},
    options: Options(receiveTimeout: const Duration(minutes: 3)),
  )).data['data'];

  Future<dynamic> upload({
    required bool document,
    required String filename,
    required String contentType,
    required Uint8List bytes,
  }) async {
    final intent = await createUpload(
      document: document,
      filename: filename,
      contentType: contentType,
      sizeBytes: bytes.length,
    );
    await _dio.put(
      absolute(intent['upload_url'] as String),
      data: bytes,
      options: Options(
        headers: {
          Headers.contentTypeHeader: contentType,
          if (!kIsWeb) Headers.contentLengthHeader: bytes.length,
        },
        sendTimeout: const Duration(minutes: 2),
      ),
    );
    return confirmUpload(
      document: document,
      uploadId: intent['upload_id'] as String,
    );
  }
}
