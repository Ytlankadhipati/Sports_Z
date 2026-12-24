import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sports_z/features/m4_common/counterpart.dart';
import 'package:sports_z/features/messages/data/models/conversation_item.dart';
import 'package:sports_z/features/messages/presentation/controllers/messages_controller.dart';
import 'package:sports_z/features/messages/presentation/screens/conversations_screen.dart';

void main() {
  final sample = [
    const ConversationItem(
      id: 'c1',
      counterpart: Counterpart(userId: 'u2', name: 'Aarav Sharma', role: 'athlete'),
      lastMessagePreview: 'See you at trials',
      unreadCount: 1,
      muted: false,
      readOnly: false,
    ),
    const ConversationItem(
      id: 'c2',
      counterpart: Counterpart(userId: 'u3', name: 'Coach Vikram', role: 'coach'),
      lastMessagePreview: 'Great sprint time!',
      unreadCount: 0,
      muted: false,
      readOnly: false,
    ),
  ];

  testWidgets('M02 ConversationsScreen filters conversations by search query', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          conversationsProvider.overrideWith((ref, query) async {
            final needle = query.trim().toLowerCase();
            if (needle.isEmpty) return sample;
            return sample
                .where(
                  (c) =>
                      c.counterpart.displayName.toLowerCase().contains(needle) ||
                      (c.lastMessagePreview ?? '').toLowerCase().contains(needle),
                )
                .toList();
          }),
        ],
        child: const MaterialApp(home: ConversationsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aarav Sharma'), findsOneWidget);
    expect(find.text('Coach Vikram'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'sprint');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.text('Aarav Sharma'), findsNothing);
    expect(find.text('Coach Vikram'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.text('Aarav Sharma'), findsOneWidget);
    expect(find.text('Coach Vikram'), findsOneWidget);
  });
}
