import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sports_z/features/connections/data/models/connection_item.dart';
import 'package:sports_z/features/connections/data/repositories/connections_repository.dart';
import 'package:sports_z/features/connections/presentation/controllers/connections_controller.dart';
import 'package:sports_z/features/connections/presentation/screens/connect_screen.dart';
import 'package:sports_z/features/connections/presentation/screens/connections_screen.dart';
import 'package:sports_z/features/m4_common/counterpart.dart';

class _FakeConnectionsRepository extends ConnectionsRepository {
  _FakeConnectionsRepository({
    required this.items,
    this.onRequest,
    this.onRespond,
    this.onBlock,
  }) : super(Dio());

  List<ConnectionItem> items;
  Future<ConnectionItem> Function(String targetUserId, String? note)? onRequest;
  Future<ConnectionItem> Function(String id, bool accept)? onRespond;
  Future<ConnectionItem> Function(String targetUserId)? onBlock;

  @override
  Future<List<ConnectionItem>> list({String? status}) async {
    return items;
  }

  @override
  Future<ConnectionItem> request(String targetUserId, {String? note}) async {
    if (onRequest != null) {
      return onRequest!(targetUserId, note);
    }
    return ConnectionItem(
      id: 'conn_new',
      status: 'requested',
      direction: 'outgoing',
      counterpart: Counterpart(userId: targetUserId, name: 'Target User'),
      blockedByMe: false,
      note: note,
    );
  }

  @override
  Future<ConnectionItem> respond(String id, {required bool accept}) async {
    if (onRespond != null) {
      return onRespond!(id, accept);
    }
    return ConnectionItem(
      id: id,
      status: accept ? 'accepted' : 'declined',
      direction: 'incoming',
      counterpart: const Counterpart(userId: 'u_other', name: 'User Other'),
      blockedByMe: false,
    );
  }

  @override
  Future<ConnectionItem> blockUser(String targetUserId) async {
    if (onBlock != null) {
      return onBlock!(targetUserId);
    }
    return ConnectionItem(
      id: 'conn_blocked',
      status: 'blocked',
      direction: 'outgoing',
      counterpart: Counterpart(userId: targetUserId, name: 'Blocked User'),
      blockedByMe: true,
    );
  }

  @override
  Future<void> unblock(String id) async {}
}

Widget _app(Widget screen, _FakeConnectionsRepository repo) => ProviderScope(
  overrides: [connectionsRepositoryProvider.overrideWithValue(repo)],
  child: MaterialApp(home: screen),
);

void main() {
  testWidgets('C01 ConnectScreen sends request and pops on success', (
    tester,
  ) async {
    var requested = false;
    final repo = _FakeConnectionsRepository(
      items: [],
      onRequest: (target, note) async {
        requested = true;
        return ConnectionItem(
          id: 'c1',
          status: 'requested',
          direction: 'outgoing',
          counterpart: Counterpart(userId: target, name: 'Coach Smith'),
          blockedByMe: false,
          note: note,
        );
      },
    );

    await tester.pumpWidget(
      _app(
        const ConnectScreen(
          targetUserId: 'coach_123',
          targetName: 'Coach Smith',
        ),
        repo,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Connect'), findsOneWidget);
    expect(find.text('Send a request to Coach Smith'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Hello coach!');
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();

    expect(requested, isTrue);
  });

  testWidgets(
    'C02 ConnectionsScreen displays incoming requests and accept works',
    (tester) async {
      var accepted = false;
      final repo = _FakeConnectionsRepository(
        items: [
          const ConnectionItem(
            id: 'conn_1',
            status: 'requested',
            direction: 'incoming',
            counterpart: Counterpart(userId: 'athlete_2', name: 'Rohan Sharma'),
            blockedByMe: false,
            note: 'Let us connect',
          ),
        ],
        onRespond: (id, accept) async {
          accepted = accept;
          return const ConnectionItem(
            id: 'conn_1',
            status: 'accepted',
            direction: 'incoming',
            counterpart: Counterpart(userId: 'athlete_2', name: 'Rohan Sharma'),
            blockedByMe: false,
          );
        },
      );

      await tester.pumpWidget(_app(const ConnectionsScreen(), repo));
      await tester.pumpAndSettle();

      expect(find.text('Connections'), findsOneWidget);
      expect(find.text('Rohan Sharma'), findsOneWidget);
      expect(find.text('Let us connect'), findsOneWidget);
      expect(find.text('Accept'), findsOneWidget);
      expect(find.text('Decline'), findsOneWidget);

      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();

      expect(accepted, isTrue);
    },
  );

  testWidgets(
    'C02 ConnectionsScreen block triggers confirmation and repository call',
    (tester) async {
      var blocked = false;
      final repo = _FakeConnectionsRepository(
        items: [
          const ConnectionItem(
            id: 'conn_2',
            status: 'accepted',
            direction: 'incoming',
            counterpart: Counterpart(userId: 'user_bad', name: 'Bad Actor'),
            blockedByMe: false,
          ),
        ],
        onBlock: (target) async {
          blocked = true;
          return ConnectionItem(
            id: 'conn_2',
            status: 'blocked',
            direction: 'incoming',
            counterpart: Counterpart(userId: target, name: 'Bad Actor'),
            blockedByMe: true,
          );
        },
      );

      await tester.pumpWidget(_app(const ConnectionsScreen(), repo));
      await tester.pumpAndSettle();

      // Switch to Connected tab
      await tester.tap(find.text('Connected'));
      await tester.pumpAndSettle();

      expect(find.text('Bad Actor'), findsOneWidget);
      await tester.tap(find.text('Block'));
      await tester.pumpAndSettle();

      // Confirmation dialog
      expect(find.text('Block Bad Actor?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Block').last);
      await tester.pumpAndSettle();

      expect(blocked, isTrue);
    },
  );

  testWidgets('C02 ConnectionsScreen shows empty state when no items in tab', (
    tester,
  ) async {
    final repo = _FakeConnectionsRepository(items: []);

    await tester.pumpWidget(_app(const ConnectionsScreen(), repo));
    await tester.pumpAndSettle();

    expect(find.text('Nothing here yet.'), findsOneWidget);
  });
}
