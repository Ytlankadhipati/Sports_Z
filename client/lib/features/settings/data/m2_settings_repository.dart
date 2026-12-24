import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_page.dart';
import '../../../core/network/dio_client.dart';

class DashboardData {
  final String displayName;
  final String sportszId;
  final int performanceTotal;
  final int activeCoachLinks;
  final int pendingCoachLinks;
  final int upcomingCount;
  final int unreadNotifications;
  final bool deletionPending;
  final String? scheduledFor;
  final int exportsCount;
  final int openReportsCount;

  const DashboardData({
    required this.displayName,
    required this.sportszId,
    required this.performanceTotal,
    required this.activeCoachLinks,
    required this.pendingCoachLinks,
    required this.upcomingCount,
    required this.unreadNotifications,
    required this.deletionPending,
    this.scheduledFor,
    required this.exportsCount,
    required this.openReportsCount,
  });

  factory DashboardData.fromJson(Map<String, dynamic> j) {
    final profile = (j['profile'] as Map?)?.cast<String, dynamic>() ?? const {};
    final stats = (j['stats'] as Map?)?.cast<String, dynamic>() ?? const {};
    final status =
        (j['account_status'] as Map?)?.cast<String, dynamic>() ?? const {};
    return DashboardData(
      displayName: profile['display_name']?.toString() ?? 'Athlete',
      sportszId: profile['sportsz_id']?.toString() ?? '',
      performanceTotal: (stats['performance_total'] as num?)?.toInt() ?? 0,
      activeCoachLinks: (stats['active_coach_links'] as num?)?.toInt() ?? 0,
      pendingCoachLinks: (stats['pending_coach_links'] as num?)?.toInt() ?? 0,
      upcomingCount: (stats['upcoming_count'] as num?)?.toInt() ?? 0,
      unreadNotifications:
          (stats['unread_notifications'] as num?)?.toInt() ?? 0,
      deletionPending: status['deletion_pending'] == true,
      scheduledFor: status['scheduled_for']?.toString(),
      exportsCount: (status['exports_count'] as num?)?.toInt() ?? 0,
      openReportsCount: (status['open_reports_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class NotificationPrefs {
  final bool pushEnabled;
  final bool emailEnabled;
  final bool messagesEnabled;
  final bool connectionsEnabled;
  final bool eventsEnabled;
  final bool opportunitiesEnabled;
  final bool verificationEnabled;
  final bool allowDirectMessages;
  final bool allowConnectionRequests;
  final bool allowCoachInvites;

  const NotificationPrefs({
    this.pushEnabled = true,
    this.emailEnabled = true,
    this.messagesEnabled = true,
    this.connectionsEnabled = true,
    this.eventsEnabled = true,
    this.opportunitiesEnabled = true,
    this.verificationEnabled = true,
    this.allowDirectMessages = true,
    this.allowConnectionRequests = true,
    this.allowCoachInvites = true,
  });

  factory NotificationPrefs.fromJson(Map<String, dynamic> j) =>
      NotificationPrefs(
        pushEnabled: j['push_enabled'] != false,
        emailEnabled: j['email_enabled'] != false,
        messagesEnabled: j['messages_enabled'] != false,
        connectionsEnabled: j['connections_enabled'] != false,
        eventsEnabled: j['events_enabled'] != false,
        opportunitiesEnabled: j['opportunities_enabled'] != false,
        verificationEnabled: j['verification_enabled'] != false,
        allowDirectMessages: j['allow_direct_messages'] != false,
        allowConnectionRequests: j['allow_connection_requests'] != false,
        allowCoachInvites: j['allow_coach_invites'] != false,
      );

  Map<String, dynamic> toJson() => {
    'push_enabled': pushEnabled,
    'email_enabled': emailEnabled,
    'messages_enabled': messagesEnabled,
    'connections_enabled': connectionsEnabled,
    'events_enabled': eventsEnabled,
    'opportunities_enabled': opportunitiesEnabled,
    'verification_enabled': verificationEnabled,
    'allow_direct_messages': allowDirectMessages,
    'allow_connection_requests': allowConnectionRequests,
    'allow_coach_invites': allowCoachInvites,
  };

  NotificationPrefs copyWith({
    bool? pushEnabled,
    bool? emailEnabled,
    bool? messagesEnabled,
    bool? connectionsEnabled,
    bool? eventsEnabled,
    bool? opportunitiesEnabled,
    bool? verificationEnabled,
    bool? allowDirectMessages,
    bool? allowConnectionRequests,
    bool? allowCoachInvites,
  }) => NotificationPrefs(
    pushEnabled: pushEnabled ?? this.pushEnabled,
    emailEnabled: emailEnabled ?? this.emailEnabled,
    messagesEnabled: messagesEnabled ?? this.messagesEnabled,
    connectionsEnabled: connectionsEnabled ?? this.connectionsEnabled,
    eventsEnabled: eventsEnabled ?? this.eventsEnabled,
    opportunitiesEnabled: opportunitiesEnabled ?? this.opportunitiesEnabled,
    verificationEnabled: verificationEnabled ?? this.verificationEnabled,
    allowDirectMessages: allowDirectMessages ?? this.allowDirectMessages,
    allowConnectionRequests:
        allowConnectionRequests ?? this.allowConnectionRequests,
    allowCoachInvites: allowCoachInvites ?? this.allowCoachInvites,
  );
}

class DataExportItem {
  final String id;
  final String status;
  final String? createdAt;

  const DataExportItem({
    required this.id,
    required this.status,
    this.createdAt,
  });

  factory DataExportItem.fromJson(Map<String, dynamic> j) => DataExportItem(
    id: j['id']?.toString() ?? '',
    status: j['status']?.toString() ?? 'queued',
    createdAt: j['created_at']?.toString(),
  );
}

class DeletionStatus {
  final String status;
  final String? scheduledFor;
  final String? reason;

  const DeletionStatus({required this.status, this.scheduledFor, this.reason});

  factory DeletionStatus.fromJson(Map<String, dynamic> j) => DeletionStatus(
    status: j['status']?.toString() ?? 'none',
    scheduledFor: j['scheduled_for']?.toString(),
    reason: j['reason']?.toString(),
  );
}

class SupportReportItem {
  final String id;
  final String category;
  final String subject;
  final String description;
  final String status;
  final String? createdAt;

  const SupportReportItem({
    required this.id,
    required this.category,
    required this.subject,
    required this.description,
    required this.status,
    this.createdAt,
  });

  factory SupportReportItem.fromJson(Map<String, dynamic> j) =>
      SupportReportItem(
        id: j['id']?.toString() ?? '',
        category: j['category']?.toString() ?? 'other',
        subject: j['subject']?.toString() ?? '',
        description: j['description']?.toString() ?? '',
        status: j['status']?.toString() ?? 'open',
        createdAt: j['created_at']?.toString(),
      );
}

class M2SettingsRepository {
  final Dio _dio;
  M2SettingsRepository([Dio? dio]) : _dio = dio ?? DioClient.instance.dio;

  Future<DashboardData> fetchDashboard() async {
    final r = await _dio.get('/me/dashboard');
    final page = ApiPage.fromResponse(r);
    return DashboardData.fromJson(
      Map<String, dynamic>.from((page.data as Map?) ?? const {}),
    );
  }

  Future<NotificationPrefs> fetchPrefs() async {
    final r = await _dio.get('/me/notification-prefs');
    final page = ApiPage.fromResponse(r);
    return NotificationPrefs.fromJson(
      Map<String, dynamic>.from((page.data as Map?) ?? const {}),
    );
  }

  Future<NotificationPrefs> savePrefs(NotificationPrefs prefs) async {
    final r = await _dio.put('/me/notification-prefs', data: prefs.toJson());
    final page = ApiPage.fromResponse(r);
    return NotificationPrefs.fromJson(
      Map<String, dynamic>.from((page.data as Map?) ?? const {}),
    );
  }

  Future<List<DataExportItem>> listExports() async {
    final r = await _dio.get('/me/data-export');
    final page = ApiPage.fromResponse(r);
    return ((page.data as List?) ?? const [])
        .map(
          (e) => DataExportItem.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  Future<DataExportItem> requestExport() async {
    final r = await _dio.post('/me/data-export');
    final page = ApiPage.fromResponse(r);
    return DataExportItem.fromJson(
      Map<String, dynamic>.from((page.data as Map?) ?? const {}),
    );
  }

  Future<DeletionStatus> requestDeletion({String? reason}) async {
    final r = await _dio.delete('/me', data: {'reason': reason});
    final page = ApiPage.fromResponse(r);
    return DeletionStatus.fromJson(
      Map<String, dynamic>.from((page.data as Map?) ?? const {}),
    );
  }

  Future<DeletionStatus> cancelDeletion() async {
    final r = await _dio.post('/me/cancel-deletion');
    final page = ApiPage.fromResponse(r);
    return DeletionStatus.fromJson(
      Map<String, dynamic>.from((page.data as Map?) ?? const {}),
    );
  }

  Future<List<SupportReportItem>> listReports() async {
    final r = await _dio.get('/me/reports');
    final page = ApiPage.fromResponse(r);
    return ((page.data as List?) ?? const [])
        .map(
          (e) =>
              SupportReportItem.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  Future<SupportReportItem> submitReport({
    required String category,
    required String subject,
    required String description,
  }) async {
    final r = await _dio.post(
      '/reports',
      data: {
        'category': category,
        'subject': subject,
        'description': description,
      },
    );
    final page = ApiPage.fromResponse(r);
    return SupportReportItem.fromJson(
      Map<String, dynamic>.from((page.data as Map?) ?? const {}),
    );
  }
}

final m2SettingsRepositoryProvider = Provider((ref) => M2SettingsRepository());
