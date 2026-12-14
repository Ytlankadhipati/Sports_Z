import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sports_z/features/profile/presentation/screens/public_id_screen.dart';

void main() {
  testWidgets(
    'PublicIdScreen renders public fields and hides photo when null',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PublicIdScreen(
            sportszId: 'SZ-PH4Z-R6FF',
            loader: (_) async => {
              'sportsz_id': 'SZ-PH4Z-R6FF',
              'full_name': 'Ayush Awasthi G',
              'photo_url': null,
              'primary_sport': 'Football',
              'playing_role': 'Striker',
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ayush Awasthi G'), findsOneWidget);
      expect(find.text('SZ-PH4Z-R6FF'), findsOneWidget);
      expect(find.text('Football'), findsOneWidget);
      expect(find.text('Striker'), findsOneWidget);
      expect(find.byIcon(Icons.person), findsOneWidget);
    },
  );

  testWidgets('PublicIdScreen shows error state and Retry reloads', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: PublicIdScreen(
          sportszId: 'SZ-PH4Z-R6FF',
          loader: (_) async {
            calls++;
            if (calls == 1) throw Exception('Not found');
            return {'sportsz_id': 'SZ-PH4Z-R6FF', 'full_name': 'Recovered'};
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Recovered'), findsOneWidget);
  });
}
