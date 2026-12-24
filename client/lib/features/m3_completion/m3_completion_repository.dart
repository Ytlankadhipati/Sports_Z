import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_page.dart';
import '../../core/network/dio_client.dart';

class ApplicationItem {
  final String id;
  final String opportunityId;
  final String opportunityTitle;
  final String status;
  final String? note;
  final String? createdAt;

  const ApplicationItem({
    required this.id,
    required this.opportunityId,
    required this.opportunityTitle,
    required this.status,
    this.note,
    this.createdAt,
  });

  factory ApplicationItem.fromJson(Map<String, dynamic> j) => ApplicationItem(
    id: j['id']?.toString() ?? '',
    opportunityId: j['opportunity_id']?.toString() ?? '',
    opportunityTitle: j['opportunity_title']?.toString() ?? 'Opportunity',
    status: j['status']?.toString() ?? 'submitted',
    note: j['note']?.toString(),
    createdAt: j['created_at']?.toString(),
  );
}

class ExploreSearchResult {
  final String id;
  final String type;
  final String title;
  final String subtitle;
  final String? sportId;

  const ExploreSearchResult({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    this.sportId,
  });

  factory ExploreSearchResult.fromJson(Map<String, dynamic> j) =>
      ExploreSearchResult(
        id: j['id']?.toString() ?? '',
        type: j['type']?.toString() ?? 'event',
        title: j['title']?.toString() ?? '',
        subtitle: j['subtitle']?.toString() ?? '',
        sportId: j['sport_id']?.toString(),
      );
}

class RecognitionItem {
  final String id;
  final String title;
  final String category;
  final String? issuer;
  final String? level;
  final String? description;
  final bool verified;

  const RecognitionItem({
    required this.id,
    required this.title,
    required this.category,
    this.issuer,
    this.level,
    this.description,
    this.verified = false,
  });

  factory RecognitionItem.fromJson(Map<String, dynamic> j) => RecognitionItem(
    id: j['id']?.toString() ?? '',
    title: j['title']?.toString() ?? '',
    category: j['category']?.toString() ?? 'award',
    issuer: j['issuer']?.toString(),
    level: j['level']?.toString(),
    description: j['description']?.toString(),
    verified: j['verified'] == true,
  );
}

class M3CompletionRepository {
  final Dio _dio;
  M3CompletionRepository([Dio? dio]) : _dio = dio ?? DioClient.instance.dio;

  Future<List<ApplicationItem>> listApplications() async {
    final r = await _dio.get('/me/applications');
    final page = ApiPage.fromResponse(r);
    return ((page.data as List?) ?? const [])
        .map(
          (e) => ApplicationItem.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  Future<ApplicationItem> withdrawApplication(String id) async {
    final r = await _dio.post('/applications/$id/withdraw');
    final page = ApiPage.fromResponse(r);
    return ApplicationItem.fromJson(
      Map<String, dynamic>.from((page.data as Map?) ?? const {}),
    );
  }

  Future<List<ExploreSearchResult>> searchExplore({
    String query = '',
    String type = 'all',
  }) async {
    final r = await _dio.get(
      '/explore/search',
      queryParameters: {'q': query, 'type': type},
    );
    final page = ApiPage.fromResponse(r);
    return ((page.data as List?) ?? const [])
        .map(
          (e) =>
              ExploreSearchResult.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  Future<List<RecognitionItem>> listRecognition() async {
    final r = await _dio.get('/me/recognition');
    final page = ApiPage.fromResponse(r);
    return ((page.data as List?) ?? const [])
        .map(
          (e) => RecognitionItem.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  Future<RecognitionItem> addRecognition({
    required String title,
    required String category,
    String? issuer,
    String? level,
  }) async {
    final r = await _dio.post(
      '/me/recognition',
      data: {
        'title': title,
        'category': category,
        'issuer': issuer,
        'level': level,
      },
    );
    final page = ApiPage.fromResponse(r);
    return RecognitionItem.fromJson(
      Map<String, dynamic>.from((page.data as Map?) ?? const {}),
    );
  }
}

final m3CompletionRepositoryProvider = Provider(
  (ref) => M3CompletionRepository(),
);
