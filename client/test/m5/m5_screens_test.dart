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
      'metric_key': 'sprint_100m',
      'value': 11.2,
      'unit': 'sec',
      'verification_status': 'verified',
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
      'status': 'uploaded',
    },
  ];
  final List<Map<String, dynamic>> documentRows = [
    {
      'public_id': 'doc-1',
      'filename': 'aadhaar_card.pdf',
      'content_type': 'application/pdf',
      'status': 'uploaded',
    },
  ];
  final List<Map<String, dynamic>> verificationRows = [
    {
      'public_id': 'ver-1',
      'domain': 'identity',
      'status': 'rejected',
      'note': 'Blur photo',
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
  Future<void> deleteMedia(String id) async {
    mediaRows.removeWhere((e) => e['public_id'] == id);
  }

  @override
  Future<List<dynamic>> documents() async => List<dynamic>.from(documentRows);

  @override
  Future<void> deleteDocument(String id) async {
    documentRows.removeWhere((e) => e['public_id'] == id);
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
  Future<dynamic> resubmitVerification(String id) async {
    resubmitted = true;
    final idx = verificationRows.indexWhere((e) => e['public_id'] == id);
    if (idx != -1) verificationRows[idx]['status'] = 'pending';
    return verificationRows[idx];
  }
}

Widget _wrap(Widget child) => MaterialApp(home: child);

void main() {
  testWidgets('PerformanceScreen lists, adds, and deletes records', (
    tester,
  ) async {
    final repo = _FakeM5Repository();
    await tester.pumpWidget(_wrap(PerformanceScreen(repository: repo)));
    await tester.pumpAndSettle();

    expect(find.text('sprint_100m'), findsOneWidget);
    expect(find.text('11.2 sec • verified'), findsOneWidget);

    await tester.tap(find.text('Add Record'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(1), 'vertical_jump');
    await tester.enterText(find.byType(TextFormField).at(2), '65');
    await tester.enterText(find.byType(TextFormField).at(3), 'cm');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('vertical_jump'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    expect(find.text('sprint_100m'), findsNothing);
  });

  testWidgets('AchievementsScreen lists and adds achievements', (tester) async {
    final repo = _FakeM5Repository();
    await tester.pumpWidget(_wrap(AchievementsScreen(repository: repo)));
    await tester.pumpAndSettle();

    expect(find.text('State Gold Medal'), findsOneWidget);

    await tester.tap(find.text('Add Achievement'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'National Qualifier',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('National Qualifier'), findsOneWidget);
  });

  testWidgets('VerificationScreen supports resubmit and new request', (
    tester,
  ) async {
    final repo = _FakeM5Repository();
    await tester.pumpWidget(_wrap(VerificationScreen(repository: repo)));
    await tester.pumpAndSettle();

    expect(find.text('identity'), findsOneWidget);
    expect(find.text('Resubmit'), findsOneWidget);

    await tester.tap(find.text('Resubmit'));
    await tester.pumpAndSettle();
    expect(repo.resubmitted, isTrue);

    await tester.tap(find.text('Request'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(repo.verificationRows.length, 2);
  });

  testWidgets(
    'MediaGalleryScreen and DocumentsScreen render and delete items',
    (tester) async {
      final repo = _FakeM5Repository();
      await tester.pumpWidget(_wrap(MediaGalleryScreen(repository: repo)));
      await tester.pumpAndSettle();
      expect(find.text('sprint_clip.mp4'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      expect(find.text('sprint_clip.mp4'), findsNothing);

      await tester.pumpWidget(_wrap(DocumentsScreen(repository: repo)));
      await tester.pumpAndSettle();
      expect(find.text('aadhaar_card.pdf'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      expect(find.text('aadhaar_card.pdf'), findsNothing);
    },
  );

  testWidgets('openAddOnStart opens Add dialog directly', (tester) async {
    final repo = _FakeM5Repository();

    await tester.pumpWidget(
      _wrap(PerformanceScreen(repository: repo, openAddOnStart: true)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Add Performance Record'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      _wrap(AchievementsScreen(repository: repo, openAddOnStart: true)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Add Achievement'), findsWidgets);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      _wrap(MediaGalleryScreen(repository: repo, openAddOnStart: true)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Upload Media'), findsWidgets);
  });
}
