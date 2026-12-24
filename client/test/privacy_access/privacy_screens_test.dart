import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sports_z/features/connections/data/models/connection_item.dart';
import 'package:sports_z/features/connections/data/repositories/connections_repository.dart';
import 'package:sports_z/features/connections/presentation/controllers/connections_controller.dart';
import 'package:sports_z/features/m4_common/counterpart.dart';
import 'package:sports_z/features/privacy_access/data/models/privacy_models.dart';
import 'package:sports_z/features/privacy_access/data/repositories/privacy_access_repository.dart';
import 'package:sports_z/features/privacy_access/presentation/controllers/privacy_access_controller.dart';
import 'package:sports_z/features/privacy_access/presentation/screens/blocked_users_screen.dart';
import 'package:sports_z/features/privacy_access/presentation/screens/privacy_center_screen.dart';
import 'package:sports_z/features/privacy_access/presentation/screens/view_as_screen.dart';

class _FakePrivacyAccessRepository extends PrivacyAccessRepository {
  _FakePrivacyAccessRepository({
    required this.schemaData,
    required this.settingsData,
    required this.previewData,
    this.onSaveSettings,
  }) : super(Dio());

  final PrivacySchema schemaData;
  final PrivacySettingsValue settingsData;
  final Map<String, dynamic> previewData;
  Future<void> Function(PrivacySettingsValue)? onSaveSettings;

  @override
  Future<PrivacySchema> schema() async => schemaData;

  @override
  Future<PrivacySettingsValue> mySettings() async => settingsData;

  @override
  Future<void> saveSettings(PrivacySettingsValue value) async {
    if (onSaveSettings != null) await onSaveSettings!(value);
  }

  @override
  Future<Map<String, dynamic>> previewAs(String audience) async => previewData;
}

class _FakeConnectionsRepoForBlocked extends ConnectionsRepository {
  _FakeConnectionsRepoForBlocked({required this.blockedItems, this.onUnblock})
    : super(Dio());

  final List<ConnectionItem> blockedItems;
  Future<void> Function(String id)? onUnblock;

  @override
  Future<List<ConnectionItem>> list({String? status}) async => blockedItems;

  @override
  Future<void> unblock(String id) async {
    if (onUnblock != null) await onUnblock!(id);
  }
}

Widget _appWithPrivacy(
  Widget screen,
  _FakePrivacyAccessRepository repo, {
  _FakeConnectionsRepoForBlocked? connRepo,
}) => ProviderScope(
  overrides: [
    privacyAccessRepositoryProvider.overrideWithValue(repo),
    if (connRepo != null)
      connectionsRepositoryProvider.overrideWithValue(connRepo),
  ],
  child: MaterialApp(home: screen),
);

void main() {
  testWidgets(
    'PR01 PrivacyCenterScreen displays settings and toggles discoverability',
    (tester) async {
      var saved = false;
      final repo = _FakePrivacyAccessRepository(
        schemaData: const PrivacySchema(
          contactPolicyOptions: ['everyone', 'coaches_only'],
          fields: [
            PrivacyField(field: 'city', visibleTo: ['public']),
          ],
          previewAudiences: ['athlete', 'coach', 'public'],
        ),
        settingsData: const PrivacySettingsValue(
          discoverable: true,
          contactPolicy: 'everyone',
          hiddenFields: {},
        ),
        previewData: {'city': 'Delhi'},
        onSaveSettings: (v) async {
          saved = true;
        },
      );

      await tester.pumpWidget(
        _appWithPrivacy(const PrivacyCenterScreen(), repo),
      );
      await tester.pumpAndSettle();

      expect(find.text('Privacy'), findsOneWidget);
      expect(find.text('Discoverable'), findsOneWidget);
      expect(find.text('Profile fields'), findsOneWidget);

      // Toggle discoverable switch
      await tester.tap(find.widgetWithText(SwitchListTile, 'Discoverable'));
      await tester.pumpAndSettle();

      expect(find.text('Save changes'), findsOneWidget);
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();

      expect(saved, isTrue);
    },
  );

  testWidgets('PR08 ViewAsScreen renders audiences and shows preview values', (
    tester,
  ) async {
    final repo = _FakePrivacyAccessRepository(
      schemaData: const PrivacySchema(
        contactPolicyOptions: [],
        fields: [],
        previewAudiences: ['athlete', 'coach'],
      ),
      settingsData: const PrivacySettingsValue(),
      previewData: {'full_name': 'Ayush Awasthi', 'city': 'Lucknow'},
    );

    await tester.pumpWidget(
      _appWithPrivacy(
        const ViewAsScreen(audiences: ['athlete', 'coach']),
        repo,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('View as'), findsOneWidget);
    expect(find.text('Another athlete'), findsOneWidget);
    expect(find.text('A coach (not linked)'), findsOneWidget);
    expect(find.text('Ayush Awasthi'), findsOneWidget);
    expect(find.text('Lucknow'), findsOneWidget);
  });

  testWidgets('PR09 BlockedUsersScreen displays blocked list and unblocks', (
    tester,
  ) async {
    var unblocked = false;
    final privacyRepo = _FakePrivacyAccessRepository(
      schemaData: const PrivacySchema(
        contactPolicyOptions: [],
        fields: [],
        previewAudiences: [],
      ),
      settingsData: const PrivacySettingsValue(),
      previewData: {},
    );
    final connRepo = _FakeConnectionsRepoForBlocked(
      blockedItems: [
        const ConnectionItem(
          id: 'b_1',
          status: 'blocked',
          direction: 'outgoing',
          counterpart: Counterpart(userId: 'u_bad', name: 'Spam User'),
          blockedByMe: true,
        ),
      ],
      onUnblock: (id) async {
        unblocked = true;
      },
    );

    await tester.pumpWidget(
      _appWithPrivacy(
        const BlockedUsersScreen(),
        privacyRepo,
        connRepo: connRepo,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Blocked users'), findsOneWidget);
    expect(find.text('Spam User'), findsOneWidget);
    expect(find.text('Unblock'), findsOneWidget);

    await tester.tap(find.text('Unblock'));
    await tester.pumpAndSettle();

    expect(unblocked, isTrue);
  });
}
