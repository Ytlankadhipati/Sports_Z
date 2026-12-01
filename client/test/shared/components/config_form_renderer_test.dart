import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sports_z/shared/components/config_form_renderer.dart';

Widget _wrap(Widget child) => MaterialApp(
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  group('ConfigFormRenderer Widget Tests', () {
    testWidgets(
      'renders approved field types: select, text, number, boolean, multiselect',
      (tester) async {
        final fields = [
          {
            'key': 'batting_style',
            'type': 'select',
            'label': 'Batting Style',
            'options': ['Right-hand bat', 'Left-hand bat'],
            'required': true,
          },
          {
            'key': 'specialty',
            'type': 'text',
            'label': 'Specialty',
            'hint': 'e.g. Yorker specialist',
          },
          {
            'key': 'bowling_speed',
            'type': 'number',
            'label': 'Bowling Speed',
            'unit': 'km/h',
            'min': 80,
            'max': 165,
          },
          {
            'key': 'is_wicketkeeper',
            'type': 'boolean',
            'label': 'Wicketkeeper Available',
          },
          {
            'key': 'roles',
            'type': 'multiselect',
            'label': 'Secondary Roles',
            'options': ['Opener', 'Middle Order', 'Finisher'],
          },
        ];

        Map<String, dynamic> changedValues = {};

        await tester.pumpWidget(
          _wrap(
            ConfigFormRenderer(
              fields: fields,
              onChanged: (vals) => changedValues = vals,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Verify labels render
        expect(find.text('Batting Style'), findsOneWidget);
        expect(find.text('Specialty'), findsOneWidget);
        expect(find.text('Bowling Speed'), findsOneWidget);
        expect(find.text('Wicketkeeper Available'), findsOneWidget);
        expect(find.text('Secondary Roles'), findsOneWidget);

        // Verify select field
        expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);

        // Verify boolean switch
        expect(find.byType(SwitchListTile), findsOneWidget);

        // Verify multiselect filter chips
        expect(find.text('Opener'), findsOneWidget);
        expect(find.text('Middle Order'), findsOneWidget);
        expect(find.text('Finisher'), findsOneWidget);

        // Tap filter chip
        await tester.tap(find.text('Opener'));
        await tester.pumpAndSettle();
        expect(changedValues['roles'], equals(['Opener']));

        // Toggle boolean switch
        await tester.tap(find.byType(SwitchListTile));
        await tester.pumpAndSettle();
        expect(changedValues['is_wicketkeeper'], isTrue);
      },
    );

    testWidgets('prepopulates existing saved initialValues', (tester) async {
      final fields = [
        {
          'key': 'batting_style',
          'type': 'select',
          'label': 'Batting Style',
          'options': ['Right-hand bat', 'Left-hand bat'],
        },
        {'key': 'jersey_number', 'type': 'number', 'label': 'Jersey Number'},
        {'key': 'bio', 'type': 'text', 'label': 'Bio'},
      ];

      final initial = {
        'batting_style': 'Left-hand bat',
        'jersey_number': 18,
        'bio': 'State champion batter',
      };

      await tester.pumpWidget(
        _wrap(ConfigFormRenderer(fields: fields, initialValues: initial)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Left-hand bat'), findsOneWidget);
      expect(find.text('18'), findsOneWidget);
      expect(find.text('State champion batter'), findsOneWidget);
    });

    testWidgets('prepopulates default values when initialValues not provided', (
      tester,
    ) async {
      final fields = [
        {
          'key': 'dominant_foot',
          'type': 'select',
          'label': 'Dominant Foot',
          'options': ['Right', 'Left', 'Both'],
          'default': 'Right',
        },
        {
          'key': 'is_captain',
          'type': 'boolean',
          'label': 'Captain',
          'default': true,
        },
      ];

      await tester.pumpWidget(_wrap(ConfigFormRenderer(fields: fields)));
      await tester.pumpAndSettle();

      expect(find.text('Right'), findsOneWidget);
      final switchTile = tester.widget<SwitchListTile>(
        find.byType(SwitchListTile),
      );
      expect(switchTile.value, isTrue);
    });

    testWidgets('handles empty configuration gracefully (fields = [])', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const ConfigFormRenderer(fields: [])));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(Form), findsNothing);
    });

    testWidgets('renders loading state when loading is true', (tester) async {
      await tester.pumpWidget(
        _wrap(const ConfigFormRenderer(fields: [], loading: true)),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Loading sport fields…'), findsOneWidget);
    });

    testWidgets('renders error state and triggers onRetry callback', (
      tester,
    ) async {
      var retryCalled = false;
      await tester.pumpWidget(
        _wrap(
          ConfigFormRenderer(
            fields: const [],
            errorMessage: 'Failed to load config.',
            onRetry: () => retryCalled = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Failed to load config.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(retryCalled, isTrue);
    });

    testWidgets(
      'displays field-level API validation errors matching field key',
      (tester) async {
        final fields = [
          {
            'key': 'batting_style',
            'type': 'select',
            'label': 'Batting Style',
            'options': ['Right-hand bat', 'Left-hand bat'],
          },
          {'key': 'speed', 'type': 'number', 'label': 'Speed'},
        ];

        final fieldErrors = {
          'batting_style': 'Invalid batting style for cricket',
          'speed': 'Speed must be between 80 and 165 km/h',
        };

        await tester.pumpWidget(
          _wrap(ConfigFormRenderer(fields: fields, fieldErrors: fieldErrors)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Invalid batting style for cricket'), findsOneWidget);
        expect(
          find.text('Speed must be between 80 and 165 km/h'),
          findsOneWidget,
        );
      },
    );

    testWidgets('validates required fields and min/max numeric constraints', (
      tester,
    ) async {
      final key = GlobalKey<ConfigFormRendererState>();
      final fields = [
        {
          'key': 'bowler_type',
          'type': 'select',
          'label': 'Bowler Type',
          'options': ['Fast', 'Spin'],
          'required': true,
        },
        {
          'key': 'speed',
          'type': 'number',
          'label': 'Speed',
          'min': 90,
          'max': 160,
        },
      ];

      await tester.pumpWidget(
        _wrap(ConfigFormRenderer(key: key, fields: fields)),
      );
      await tester.pumpAndSettle();

      // Validate empty required field
      final validInitial = key.currentState!.validate();
      await tester.pumpAndSettle();
      expect(validInitial, isFalse);
      expect(find.text('Please select Bowler Type.'), findsOneWidget);

      // Enter out-of-range number
      await tester.enterText(find.byType(TextFormField).last, '200');
      await tester.pumpAndSettle();
      final validRange = key.currentState!.validate();
      await tester.pumpAndSettle();
      expect(validRange, isFalse);
      expect(find.text('Maximum value is 160.'), findsOneWidget);

      // Select required Bowler Type
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fast').last);
      await tester.pumpAndSettle();

      // Enter valid number
      await tester.enterText(find.byType(TextFormField).last, '140');
      await tester.pumpAndSettle();
      final validNow = key.currentState!.validate();
      await tester.pumpAndSettle();
      expect(validNow, isTrue);
      expect(find.text('Maximum value is 160.'), findsNothing);
    });

    testWidgets(
      'supports conditional visibility when dependent field matches',
      (tester) async {
        final fields = [
          {
            'key': 'role',
            'type': 'select',
            'label': 'Primary Role',
            'options': ['Batter', 'Bowler'],
          },
          {
            'key': 'bowling_arm',
            'type': 'select',
            'label': 'Bowling Arm',
            'options': ['Right', 'Left'],
            'conditional': {'depends_on': 'role', 'equals': 'Bowler'},
          },
        ];

        await tester.pumpWidget(_wrap(ConfigFormRenderer(fields: fields)));
        await tester.pumpAndSettle();

        // Initially 'Bowler' is not selected, so 'Bowling Arm' is not visible
        expect(find.text('Primary Role'), findsOneWidget);
        expect(find.text('Bowling Arm'), findsNothing);

        // Select 'Bowler'
        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Bowler').last);
        await tester.pumpAndSettle();

        // Now 'Bowling Arm' should be visible
        expect(find.text('Bowling Arm'), findsOneWidget);
      },
    );
  });
}
