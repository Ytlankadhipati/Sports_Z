import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_page.dart';
import '../../../core/network/dio_client.dart';
import '../../../shared/design_system/verification_badge.dart';

class CoachProfileItem {
  final String publicId;
  final String? userId; // Present ONLY on detail when canConnect == true
  final String fullName;
  final String? photoUrl;
  final List<String> sportIds;
  final String? city;
  final String? region;
  final String? organization;
  final String? title;
  final VerificationState verification;
  final String? bio;
  final int? experienceYears;
  final List<String> certifications;
  final bool canConnect;

  const CoachProfileItem({
    required this.publicId,
    this.userId,
    required this.fullName,
    this.photoUrl,
    this.sportIds = const [],
    this.city,
    this.region,
    this.organization,
    this.title,
    this.verification = VerificationState.pending,
    this.bio,
    this.experienceYears,
    this.certifications = const [],
    this.canConnect = false,
  });

  factory CoachProfileItem.fromJson(Map<String, dynamic> j) => CoachProfileItem(
    publicId: j['public_id']?.toString() ?? '',
    userId: j['user_id']?.toString(),
    fullName: j['full_name']?.toString() ?? 'Coach',
    photoUrl: j['photo_url']?.toString(),
    sportIds: (j['sport_ids'] as List? ?? const [])
        .map((e) => e.toString())
        .toList(),
    city: j['city']?.toString(),
    region: j['region']?.toString(),
    organization: j['organization']?.toString(),
    title: j['title']?.toString(),
    verification: VerificationStateX.fromApi(
      j['verification_status']?.toString(),
    ),
    bio: j['bio']?.toString(),
    experienceYears: (j['experience_years'] as num?)?.toInt(),
    certifications: (j['certifications'] as List? ?? const [])
        .map((e) => e.toString())
        .toList(),
    canConnect: j['can_connect'] == true,
  );
}

class RecruiterProfileItem {
  final String publicId;
  final String? userId; // Present ONLY on detail when canConnect == true
  final String fullName;
  final String? photoUrl;
  final String? organization;
  final String? title;
  final List<String> sportIds;
  final String? city;
  final String? region;
  final VerificationState verification;
  final String? bio;
  final List<String> activeRoles;
  final bool canConnect;

  const RecruiterProfileItem({
    required this.publicId,
    this.userId,
    required this.fullName,
    this.photoUrl,
    this.organization,
    this.title,
    this.sportIds = const [],
    this.city,
    this.region,
    this.verification = VerificationState.pending,
    this.bio,
    this.activeRoles = const [],
    this.canConnect = false,
  });

  factory RecruiterProfileItem.fromJson(Map<String, dynamic> j) =>
      RecruiterProfileItem(
        publicId: j['public_id']?.toString() ?? '',
        userId: j['user_id']?.toString(),
        fullName: j['full_name']?.toString() ?? 'Recruiter',
        photoUrl: j['photo_url']?.toString(),
        organization: j['organization']?.toString(),
        title: j['title']?.toString(),
        sportIds: (j['sport_ids'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(),
        city: j['city']?.toString(),
        region: j['region']?.toString(),
        verification: VerificationStateX.fromApi(
          j['verification_status']?.toString(),
        ),
        bio: j['bio']?.toString(),
        activeRoles: (j['active_roles'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(),
        canConnect: j['can_connect'] == true,
      );
}

class DirectoryRepository {
  final Dio _dio;
  DirectoryRepository([Dio? dio]) : _dio = dio ?? DioClient.instance.dio;

  Future<List<CoachProfileItem>> listCoaches({
    String? query,
    String? sportId,
    bool verifiedOnly = false,
  }) async {
    final r = await _dio.get(
      '/coaches',
      queryParameters: {
        if (query != null && query.isNotEmpty) 'q': query,
        if (sportId != null && sportId.isNotEmpty) 'sport_id': sportId,
        if (verifiedOnly) 'verified_only': true,
      },
    );
    final page = ApiPage.fromResponse(r);
    return ((page.data as List?) ?? const [])
        .map(
          (e) => CoachProfileItem.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  Future<CoachProfileItem> getCoach(String publicId) async {
    final r = await _dio.get('/coaches/$publicId');
    final page = ApiPage.fromResponse(r);
    return CoachProfileItem.fromJson(
      Map<String, dynamic>.from((page.data as Map?) ?? const {}),
    );
  }

  Future<List<RecruiterProfileItem>> listRecruiters({
    String? query,
    String? sportId,
    bool verifiedOnly = false,
  }) async {
    final r = await _dio.get(
      '/recruiters',
      queryParameters: {
        if (query != null && query.isNotEmpty) 'q': query,
        if (sportId != null && sportId.isNotEmpty) 'sport_id': sportId,
        if (verifiedOnly) 'verified_only': true,
      },
    );
    final page = ApiPage.fromResponse(r);
    return ((page.data as List?) ?? const [])
        .map(
          (e) => RecruiterProfileItem.fromJson(
            Map<String, dynamic>.from(e as Map),
          ),
        )
        .toList();
  }

  Future<RecruiterProfileItem> getRecruiter(String publicId) async {
    final r = await _dio.get('/recruiters/$publicId');
    final page = ApiPage.fromResponse(r);
    return RecruiterProfileItem.fromJson(
      Map<String, dynamic>.from((page.data as Map?) ?? const {}),
    );
  }
}

final directoryRepositoryProvider = Provider((ref) => DirectoryRepository());
