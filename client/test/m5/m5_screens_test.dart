import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sports_z/features/achievements/presentation/achievements_screen.dart';
import 'package:sports_z/features/documents/presentation/documents_screen.dart';
import 'package:sports_z/features/media/presentation/media_gallery_screen.dart';
import 'package:sports_z/features/performance/data/m5_repository.dart';
import 'package:sports_z/features/performance/presentation/performance_screen.dart';
import 'package:sports_z/features/verification/presentation/verification_screen.dart';

class _FakeM5Repository extends M5Repository {
  _FakeM5Repository() : super(dio: Dio());

  final List<Map<String, dynamic>> perfRows = [
    {
      'public_id': 'perf-1',
      'sport_id': 'athletics',
      'metric_key': 'sprint_100m',
      'value': 11.2,
      'unit': 'sec',
      'verification_status': 'verified',
    },
    {
      'public_id': 'perf-2',
      'sport_id': 'athletics',
      'metric_key': 'long_jump',
      'value': 6.4,
      'unit': 'm',
      'verification_status': 'pending',
    },
  ];
  final List<Map<String, dynamic>> achievementRows = [
    {
      'public_id': 'ach-1',
      'title': 'State Gold Medal',
      'achievement_type': 'medal',
      'verification_status': 'pending',
    },
  ];
  final List<Map<String, dynamic>> mediaRows = [
    {
      'public_id': 'med-1',
      'filename': 'sprint_clip.mp4',
      'content_type': 'video/mp4',
      'status': 'ready',
    },
  ];
  final List<Map<String, dynamic>> documentRows = [
    {
      'public_id': 'doc-1',
      'filename': 'aadhaar_card.pdf',
      'content_type': 'application/pdf',
      'status': 'ready',
    },
  ];
  final List<Map<String, dynamic>> verificationRows = [
    {
      'public_id': 'ver-1',
      'domain': 'identity',
      'status': 'rejected',
      'note': 'Blur photo',
      'document_ids': ['doc-1'],
      'history': [
        {'status': 'rejected', 'at': '2026-12-01', 'reason': 'Blur photo'},
      ],
    },
  ];

  bool resubmitted = false;

  @override
  Future<List<dynamic>> performance({String? metricKey}) async =>
      List<dynamic>.from(perfRows);

  @override
  Future<dynamic> addPerformance(Map<String, dynamic> body) async {
    final created = {
      'public_id': 'perf-${perfRows.length + 1}',
      ...body,
      'verification_status': 'pending',
    };
    perfRows.add(created);
    return created;
  }

  @override
  Future<void> deletePerformance(String id) async {
    perfRows.removeWhere((e) => e['public_id'] == id);
  }

  @override
  Future<List<dynamic>> achievements() async =>
      List<dynamic>.from(achievementRows);

  @override
  Future<dynamic> addAchievement(Map<String, dynamic> body) async {
    final created = {
      'public_id': 'ach-${achievementRows.length + 1}',
      ...body,
      'verification_status': 'pending',
    };
    achievementRows.add(created);
    return created;
  }

  @override
  Future<void> deleteAchievement(String id) async {
    achievementRows.removeWhere((e) => e['public_id'] == id);
  }

  @override
  Future<List<dynamic>> media() async => List<dynamic>.from(mediaRows);

  @override
  Future<List<dynamic>> documents() async => List<dynamic>.from(documentRows);

  @override
  Future<void> deleteAsset(String kind, String id) async {
    if (kind == 'media') {
      mediaRows.removeWhere((e) => e['public_id'] == id);
    } else {
      documentRows.removeWhere((e) => e['public_id'] == id);
    }
  }

  @override
  Future<List<dynamic>> verification() async =>
      List<dynamic>.from(verificationRows);

  @override
  Future<dynamic> requestVerification(Map<String, dynamic> body) async {
    final created = {
      'public_id': 'ver-${verificationRows.length + 1}',
      ...body,
      'status': 'pending',
    };
    verificationRows.add(created);
    return created;
  }

  @override
  Future<dynamic> resubmitVerification(
    String id, [
    Map<String, dynamic> body = const {},
  ]) async {
    resubmitted = true;
    final idx = verificationRows.indexWhere((e) => e['public_id'] == id);
    if (idx != -1) verificationRows[idx]['status'] = 'pending';
    return verificationRows[idx];
  }

  @override
  Future<Map<String, dynamic>> detail(String kind, String id) async {
    final list = switch (kind) {
      'performance' => perfRows,
      'achievements' => achievementRows,
      'media' => mediaRows,
      'documents' => documentRows,
      _ => verificationRows,
    };
    return Map<String, dynamic>.from(
      list.firstWhere((e) => e['public_id'] == id),
    );
  }
}

Widget _wrap(Widget child) => MaterialApp(home: child);

void main() {
  testWidgets('PerformanceScreen lists, adds, and deletes records via detail', (
    tester,
  ) async {
    final repo = _FakeM5Repository();
    await tester.pumpWidget(_wrap(PerformanceScreen(repository: repo)));
    await tester.pumpAndSettle();

    expect(find.text('sprint_100m'), findsOneWidget);
    expect(find.text('11.2 sec verified'), findsOneWidget);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'athletics');
    await tester.enterText(find.byType(TextField).at(1), 'vertical_jump');
    await tester.enterText(find.byType(TextField).at(2), '65');
    await tester.enterText(find.byType(TextField).at(3), 'cm');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('vertical_jump'), findsOneWidget);

    // Delete unverified record via detail screen
    await tester.tap(find.text('long_jump'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Delete'));
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(find.text('long_jump'), findsNothing);
  });

  testWidgets('AchievementsScreen lists and adds achievements', (tester) async {
    final repo = _FakeM5Repository();
    await tester.pumpWidget(_wrap(AchievementsScreen(repository: repo)));
    await tester.pumpAndSettle();

    expect(find.text('State Gold Medal'), findsOneWidget);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'National Qualifier');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('National Qualifier'), findsOneWidget);
  });

  testWidgets('VerificationScreen supports detail resubmit and new request', (
    tester,
  ) async {
    final repo = _FakeM5Repository();
    await tester.pumpWidget(_wrap(VerificationScreen(repository: repo)));
    await tester.pumpAndSettle();

    expect(find.text('identity'), findsOneWidget);

    await tester.tap(find.text('identity'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('V05 · Resubmit'));
    expect(find.text('V05 · Resubmit'), findsOneWidget);

    await tester.tap(find.text('V05 · Resubmit'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Submit for review'));
    await tester.tap(find.text('Submit for review'));
    await tester.pumpAndSettle();
    expect(repo.resubmitted, isTrue);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Request'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('aadhaar_card.pdf'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Submit for review'));
    await tester.tap(find.text('Submit for review'));
    await tester.pumpAndSettle();
    expect(repo.verificationRows.length, 2);
  });

  testWidgets('MediaGalleryScreen and DocumentsScreen render and delete items', (
    tester,
  ) async {
    final repo = _FakeM5Repository();
    await tester.pumpWidget(_wrap(MediaGalleryScreen(repository: repo)));
    await tester.pumpAndSettle();
    expect(find.text('sprint_clip.mp4'), findsOneWidget);

    await tester.tap(find.text('sprint_clip.mp4'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Delete'));
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(find.text('sprint_clip.mp4'), findsNothing);

    await tester.pumpWidget(_wrap(DocumentsScreen(repository: repo)));
    await tester.pumpAndSettle();
    expect(find.text('aadhaar_card.pdf'), findsOneWidget);

    await tester.tap(find.text('aadhaar_card.pdf'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Delete'));
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(find.text('aadhaar_card.pdf'), findsNothing);
  });

  testWidgets('openAddOnStart opens Add/Upload screen directly', (
    tester,
  ) async {
    final repo = _FakeM5Repository();

    await tester.pumpWidget(
      _wrap(PerformanceScreen(repository: repo, openAddOnStart: true)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Add performance'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      _wrap(AchievementsScreen(repository: repo, openAddOnStart: true)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Add achievement'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      _wrap(MediaGalleryScreen(repository: repo, openAddOnStart: true)),
    );
    await tester.pumpAndSettle();
    expect(find.text('P18 · Upload media'), findsOneWidget);
  });
}
