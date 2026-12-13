import '../../../shared/design_system/verification_badge.dart';

/// Response of GET /me/home (composed read model, stores nothing).
/// A section that is null means "that source failed", the rest still render.
class HomeProfile {
  final String displayName;
  final String? photoUrl;
  final String sportszId;
  final VerificationState verification;
  HomeProfile({
    required this.displayName,
    required this.photoUrl,
    required this.sportszId,
    required this.verification,
  });

  factory HomeProfile.fromJson(Map<String, dynamic> j) => HomeProfile(
        displayName: j['display_name'] as String? ?? 'Athlete',
        photoUrl: j['photo_url'] as String?,
        sportszId: j['sportsz_id'] as String? ?? '',
        verification:
            VerificationStateX.fromApi(j['verification_status'] as String?),
      );
}

class HomePerformanceItem {
  final String id;
  final String sport;
  final String metric;
  final String value;
  final DateTime? recordedAt;
  final VerificationState verification;
  HomePerformanceItem({
    required this.id,
    required this.sport,
    required this.metric,
    required this.value,
    required this.recordedAt,
    required this.verification,
  });

  factory HomePerformanceItem.fromJson(Map<String, dynamic> j) {
    final unit = j['unit'] as String?;
    final v = '${j['value'] ?? ''}${unit == null ? '' : ' $unit'}';
    return HomePerformanceItem(
      id: j['id'] as String,
      sport: j['sport'] as String? ?? '',
      metric: j['metric'] as String? ?? '',
      value: v,
      recordedAt: DateTime.tryParse(j['recorded_at'] ?? ''),
      verification:
          VerificationStateX.fromApi(j['verification_status'] as String?),
    );
  }
}

class HomeUpcomingItem {
  final String id;
  final bool isEvent; // false = opportunity
  final String title;
  final DateTime? startsAt;
  final String? location;
  HomeUpcomingItem({
    required this.id,
    required this.isEvent,
    required this.title,
    required this.startsAt,
    required this.location,
  });

  factory HomeUpcomingItem.fromJson(Map<String, dynamic> j) => HomeUpcomingItem(
        id: j['id'] as String,
        isEvent: (j['kind'] as String?) != 'opportunity',
        title: j['title'] as String? ?? '',
        startsAt: DateTime.tryParse(
           (j['starts_at'] ?? j['deadline'] ?? '') as String,
        ),
        location: j['location'] as String?,
      );
}

class HomeData {
  final HomeProfile? profile;
  final int? performanceTotal;
  final List<HomePerformanceItem>? recentPerformance;
  final List<HomeUpcomingItem>? upcoming;
  final int? activeCoachLinks;
  final int? unreadNotifications;

  const HomeData({
    this.profile,
    this.performanceTotal,
    this.recentPerformance,
    this.upcoming,
    this.activeCoachLinks,
    this.unreadNotifications,
  });

  bool get hasMissingSection =>
      profile == null ||
      recentPerformance == null ||
      upcoming == null ||
      activeCoachLinks == null ||
      unreadNotifications == null;

  factory HomeData.fromJson(Map<String, dynamic> j) {
    final perf = j['performance'] as Map<String, dynamic>?;
    final links = j['links'] as Map<String, dynamic>?;
    final notif = j['notifications'] as Map<String, dynamic>?;
    return HomeData(
      profile: j['profile'] == null
          ? null
          : HomeProfile.fromJson(j['profile'] as Map<String, dynamic>),
      performanceTotal: perf?['total'] as int?,
      recentPerformance: (perf?['recent'] as List?)
          ?.map((e) => HomePerformanceItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      upcoming: (j['upcoming'] as List?)
          ?.map((e) => HomeUpcomingItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      activeCoachLinks: links?['active'] as int?,
      unreadNotifications: notif?['unread'] as int?,
    );
  }
}
