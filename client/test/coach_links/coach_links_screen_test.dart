import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sports_z/features/coach_links/data/models/coach_link_item.dart';
import 'package:sports_z/features/coach_links/data/repositories/coach_links_repository.dart';
import 'package:sports_z/features/coach_links/presentation/controllers/coach_links_controller.dart';
import 'package:sports_z/features/coach_links/presentation/screens/coach_link_detail_screen.dart';
import 'package:sports_z/features/coach_links/presentation/screens/coach_links_screen.dart';
import 'package:sports_z/features/m4_common/counterpart.dart';

class _FakeCoachLinksRepository extends CoachLinksRepository {
  _FakeCoachLinksRepository({
    required this.items,
    this.onApprove,
    this.onDecline,
    this.onEnd,
  }) : super(Dio());

  List<CoachLinkItem> items;
  Future<CoachLinkItem> Function(String id)? onApprove;
  Future<CoachLinkItem> Function(String id)? onDecline;
  Future<CoachLinkItem> Function(String id)? onEnd;

  @override
  Future<List<CoachLinkItem>> list({String? status}) async => items;

  @override
  Future<CoachLinkItem> approve(String id) async {
    if (onApprove != null) return onApprove!(id);
    return CoachLinkItem(
      id: id,
      status: 'active',
      sportId: 'cricket',
      initiatedByMe: false,
      myRole: 'athlete',
      counterpart: const Counterpart(userId: 'c_1', name: 'Coach Rahul'),
    );
  }

  @override
  Future<CoachLinkItem> decline(String id) async {
    if (onDecline != null) return onDecline!(id);
    return CoachLinkItem(
      id: id,
      status: 'declined',
      sportId: 'cricket',
      initiatedByMe: false,
      myRole: 'athlete',
      counterpart: const Counterpart(userId: 'c_1', name: 'Coach Rahul'),
    );
  }

  @override
  Future<CoachLinkItem> end(String id) async {
    if (onEnd != null) return onEnd!(id);
    return CoachLinkItem(
      id: id,
      status: 'ended',
      sportId: 'cricket',
      initiatedByMe: true,
      myRole: 'athlete',
      counterpart: const Counterpart(userId: 'c_1', name: 'Coach Rahul'),
    );
  }
}

Widget _app(Widget screen, _FakeCoachLinksRepository repo) => ProviderScope(
  overrides: [coachLinksRepositoryProvider.overrideWithValue(repo)],
  child: MaterialApp(home: screen),
);

void main() {
  testWidgets(
    'L01 CoachLinksScreen renders request and approve triggers callback',
    (tester) async {
      var approved = false;
      final repo = _FakeCoachLinksRepository(
        items: [
          const CoachLinkItem(
            id: 'link_1',
            status: 'requested',
            sportId: 'cricket',
            initiatedByMe: false,
            myRole: 'athlete',
            counterpart: Counterpart(userId: 'c_1', name: 'Coach Dravid'),
          ),
        ],
        onApprove: (id) async {
          approved = true;
          return const CoachLinkItem(
            id: 'link_1',
            status: 'active',
            sportId: 'cricket',
            initiatedByMe: false,
            myRole: 'athlete',
            counterpart: Counterpart(userId: 'c_1', name: 'Coach Dravid'),
          );
        },
      );

      await tester.pumpWidget(_app(const CoachLinksScreen(), repo));
      await tester.pumpAndSettle();

      expect(find.text('Coach links'), findsOneWidget);
      expect(find.text('Coach Dravid'), findsOneWidget);
      expect(find.text('cricket'), findsOneWidget);
      expect(find.text('Approve'), findsOneWidget);
      expect(find.text('Decline'), findsOneWidget);

      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();

      expect(approved, isTrue);
    },
  );

  testWidgets('L01 CoachLinksScreen decline triggers decline callback', (
    tester,
  ) async {
    var declined = false;
    final repo = _FakeCoachLinksRepository(
      items: [
        const CoachLinkItem(
          id: 'link_1',
          status: 'requested',
          sportId: 'cricket',
          initiatedByMe: false,
          myRole: 'athlete',
          counterpart: Counterpart(userId: 'c_1', name: 'Coach Dravid'),
        ),
      ],
      onDecline: (id) async {
        declined = true;
        return const CoachLinkItem(
          id: 'link_1',
          status: 'declined',
          sportId: 'cricket',
          initiatedByMe: false,
          myRole: 'athlete',
          counterpart: Counterpart(userId: 'c_1', name: 'Coach Dravid'),
        );
      },
    );

    await tester.pumpWidget(_app(const CoachLinksScreen(), repo));
    await tester.pumpAndSettle();

    expect(find.text('Decline'), findsOneWidget);
    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();

    expect(declined, isTrue);
  });

  testWidgets(
    'L02 CoachLinkDetailScreen displays active link details and end action',
    (tester) async {
      var ended = false;
      final repo = _FakeCoachLinksRepository(
        items: [],
        onEnd: (id) async {
          ended = true;
          return const CoachLinkItem(
            id: 'link_2',
            status: 'ended',
            sportId: 'football',
            initiatedByMe: true,
            myRole: 'athlete',
            counterpart: Counterpart(userId: 'c_2', name: 'Coach Pep'),
          );
        },
      );

      const link = CoachLinkItem(
        id: 'link_2',
        status: 'active',
        sportId: 'football',
        initiatedByMe: true,
        myRole: 'athlete',
        counterpart: Counterpart(userId: 'c_2', name: 'Coach Pep'),
      );

      await tester.pumpWidget(
        _app(const CoachLinkDetailScreen(link: link), repo),
      );
      await tester.pumpAndSettle();

      expect(find.text('Coach Pep'), findsOneWidget);
      expect(find.text('Your coach'), findsOneWidget);
      expect(find.text('football'), findsOneWidget);
      expect(find.text('End link'), findsOneWidget);

      await tester.tap(find.text('End link'));
      await tester.pumpAndSettle();

      // Confirm dialog appears
      expect(find.text('End this link?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Confirm'));
      await tester.pumpAndSettle();

      expect(ended, isTrue);
    },
  );
}
