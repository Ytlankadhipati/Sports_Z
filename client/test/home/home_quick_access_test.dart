import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sports_z/features/home/home_repository.dart';
import 'package:sports_z/features/home/home_screen.dart';
import 'package:sports_z/features/home/models/home_data.dart';
import 'package:sports_z/shared/design_system/verification_badge.dart';

class _FakeHomeRepository extends HomeRepository {
  _FakeHomeRepository() : super(Dio());

  @override
  Future<HomeData> fetch() async => HomeData(
    profile: HomeProfile(
      displayName: 'Aarav Sharma',
      photoUrl: null,
      sportszId: 'SZ-1234-ABCD',
      verification: VerificationState.verified,
    ),
    performanceTotal: 2,
    recentPerformance: const [],
    upcoming: const [],
    activeCoachLinks: 1,
    unreadNotifications: 0,
  );
}

void main() {
  for (final target in const [
    ('Dashboard', '/dashboard', 'Dashboard Target'),
    ('Explore', '/explore', 'Explore Target'),
    ('Applications', '/applications', 'Applications Target'),
    ('Recognition', '/recognition', 'Recognition Target'),
  ]) {
    testWidgets('AthleteHomeScreen navigates to ${target.$2}', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            homeRepositoryProvider.overrideWithValue(_FakeHomeRepository()),
          ],
          child: MaterialApp(
            routes: {
              target.$2: (_) => Scaffold(body: Text(target.$3)),
            },
            home: const AthleteHomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text(target.$1),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text(target.$1));
      await tester.pumpAndSettle();
      await tester.tap(find.text(target.$1));
      await tester.pumpAndSettle();

      expect(find.text(target.$3), findsOneWidget);
    });
  }
}
