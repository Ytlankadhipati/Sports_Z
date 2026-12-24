import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sports_z/features/profile/presentation/screens/athlete_viewer_screen.dart';

void main() {
  testWidgets('AthleteViewerScreen renders projected athlete fields', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AthleteViewerScreen(
          sportszId: 'SZ-ATH1-0001',
          loader: (_) async => {
            'sportsz_id': 'SZ-ATH1-0001',
            'full_name': 'Target Athlete',
            'city': 'Lucknow',
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Target Athlete'), findsWidgets);
    expect(find.text('SZ-ATH1-0001'), findsOneWidget);
    expect(find.text('Lucknow'), findsOneWidget);
    expect(find.text('Connect'), findsOneWidget);
  });

  testWidgets('AthleteViewerScreen shows error and Retry recovers', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: AthleteViewerScreen(
          sportszId: 'SZ-ATH1-0001',
          loader: (_) async {
            calls++;
            if (calls == 1) throw Exception('boom');
            return {'sportsz_id': 'SZ-ATH1-0001', 'full_name': 'Recovered'};
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Recovered'), findsWidgets);
  });
}
