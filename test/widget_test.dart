import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:bigfoot/main.dart';
import 'package:bigfoot/database/database_helper.dart';
import 'package:bigfoot/models/trail.dart';

import 'package:bigfoot/screens/dashboard_screen.dart';
import 'package:bigfoot/screens/trail_form_screen.dart';
import 'package:bigfoot/screens/hike_tracker_screen.dart';
import 'package:bigfoot/screens/history_screen.dart';
import 'package:bigfoot/screens/settings_screen.dart';
import 'package:bigfoot/screens/recommendation_screen.dart';
import 'package:bigfoot/screens/offline_map_screen.dart';
import 'package:flutter/services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  final database = DatabaseHelper.instance;

  const sampleTrail = Trail(
    name: 'Lake Trail',
    distance: 2.5,
    difficulty: 'Easy',
    terrain: 'Lakeside',
    estimatedMinutes: 60,
    condition: 'Dry',
    notes: 'Widget testing trail',
    updatedAt: '2026-12-06T12:00:00Z',
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});

    await database.configureTestDatabase(inMemoryDatabasePath);

    await database.database;
  });

  tearDown(() async {
    await database.resetDatabaseConfiguration();
  });

  Future<void> settleApp(WidgetTester tester) async {
    for (var attempt = 0; attempt < 200; attempt++) {
      await tester.pump(const Duration(milliseconds: 100));

      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 25));
      });

      await tester.pump();

      final loadingIndicators = find.byType(CircularProgressIndicator);

      if (loadingIndicators.evaluate().isEmpty &&
          !tester.binding.hasScheduledFrame) {
        return;
      }
    }

    fail('BigFoot did not finish loading.');
  }

  Future<void> launchApp(WidgetTester tester, {bool seedTrail = false}) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(800, 1400);

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.runAsync(() async {
      rootBundle.evict('assets/maps/trail_maps.json');

      await rootBundle.loadString('assets/maps/trail_maps.json');

      if (seedTrail) {
        await database.insertTrail(sampleTrail);
      }
    });

    await tester.pumpWidget(const BigFootApp());

    await settleApp(tester);
  }

  Future<void> navigateTo(WidgetTester tester, String destination) async {
    final navigationItem = find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(destination),
    );

    await tester.tap(navigationItem);

    await settleApp(tester);
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();

    await tester.tap(finder);

    await settleApp(tester);
  }

  group('BigFoot startup and dashboard', () {
    testWidgets('T1: BigFoot launches successfully', (tester) async {
      await launchApp(tester);

      expect(find.byType(BigFootApp), findsOneWidget);

      expect(find.byType(MainNavigationScreen), findsOneWidget);

      expect(find.text('Hi, Adventurer!'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('T2: All five navigation destinations appear', (tester) async {
      await launchApp(tester);

      expect(find.byType(NavigationDestination), findsNWidgets(5));

      for (final destination in [
        'Home',
        'Trails',
        'Track',
        'Activity',
        'Settings',
      ]) {
        expect(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(destination),
          ),
          findsOneWidget,
        );
      }
    });

    testWidgets('T3: Dashboard statistics appear', (tester) async {
      await launchApp(tester);

      expect(find.text('Completed Hikes'), findsOneWidget);

      expect(find.text('Total Distance'), findsOneWidget);

      expect(find.text('Elevation Gain'), findsOneWidget);

      expect(find.text('Saved Trails'), findsOneWidget);

      expect(find.byType(StatCard), findsNWidgets(4));
    });

    testWidgets('T4: Empty database displays empty state', (tester) async {
      await launchApp(tester);

      expect(find.text('No trails saved yet.'), findsOneWidget);

      expect(find.text('Add your first hiking trail!'), findsOneWidget);
    });

    testWidgets('T5: Saved trail appears on dashboard', (tester) async {
      await launchApp(tester, seedTrail: true);

      expect(find.text('Lake Trail'), findsOneWidget);

      expect(find.text('2.5 mi'), findsOneWidget);

      expect(find.text('Estimated time: 60 min'), findsOneWidget);

      expect(find.text('Condition: Dry'), findsOneWidget);

      expect(find.text('No trails saved yet.'), findsNothing);
    });
  });

  group('BigFoot trail form', () {
    testWidgets('T6: Trails tab opens creation form', (tester) async {
      await launchApp(tester);

      await navigateTo(tester, 'Trails');

      expect(find.byType(TrailFormScreen), findsOneWidget);

      expect(find.text('Add New Trail'), findsOneWidget);

      expect(find.text('Manage Trails'), findsOneWidget);

      expect(find.text('Trail name'), findsOneWidget);
    });

    testWidgets('T7: Empty trail name is rejected', (tester) async {
      await launchApp(tester);

      await navigateTo(tester, 'Trails');

      await tapVisible(tester, find.text('Save Trail'));

      final validationMessage = find.text('Enter a trail name.');

      expect(validationMessage, findsOneWidget);

      await tester.ensureVisible(validationMessage);

      await tester.pumpAndSettle();

      final trails = await tester.runAsync(() => database.getTrails());

      expect(trails, isEmpty);
    });

    testWidgets('T8: Distance controls update the slider', (tester) async {
      await launchApp(tester);

      await navigateTo(tester, 'Trails');

      final slider = find.descendant(
        of: find.byType(TrailFormScreen),
        matching: find.byType(Slider),
      );

      expect(tester.widget<Slider>(slider).value, 1.0);

      expect(find.text('Distance: 1.0 miles'), findsOneWidget);

      await tapVisible(tester, find.byTooltip('Increase distance'));

      expect(tester.widget<Slider>(slider).value, closeTo(1.1, 0.0001));

      expect(find.text('Distance: 1.1 miles'), findsOneWidget);

      await tapVisible(tester, find.byTooltip('Decrease distance'));

      expect(tester.widget<Slider>(slider).value, closeTo(1.0, 0.0001));

      expect(find.text('Distance: 1.0 miles'), findsOneWidget);

      // Also verify the slider's change callback.
      tester.widget<Slider>(slider).onChanged!(5.0);

      await tester.pumpAndSettle();

      expect(find.text('Distance: 5.0 miles'), findsOneWidget);
    });
  });

  group('BigFoot navigation and settings', () {
    testWidgets('T9: Track tab opens hike tracker', (tester) async {
      await launchApp(tester);

      await navigateTo(tester, 'Track');

      expect(find.byType(HikeTrackerScreen), findsOneWidget);

      expect(find.text('Hike Tracker'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('T10: Activity tab opens hiking history', (tester) async {
      await launchApp(tester);

      await navigateTo(tester, 'Activity');

      expect(find.byType(HistoryScreen), findsOneWidget);

      expect(find.text('My Activity'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('T11: Settings tab opens profile settings', (tester) async {
      await launchApp(tester);

      await navigateTo(tester, 'Settings');

      expect(find.byType(SettingsScreen), findsOneWidget);

      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Settings'),
        ),
        findsOneWidget,
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('T12: Settings switch changes its value', (tester) async {
      await launchApp(tester);

      await navigateTo(tester, 'Settings');

      final switches = find.descendant(
        of: find.byType(SettingsScreen),
        matching: find.byType(Switch),
      );

      expect(switches, findsWidgets);

      final firstSwitch = switches.first;

      final initialValue = tester.widget<Switch>(firstSwitch).value;

      await tapVisible(tester, firstSwitch);

      final updatedValue = tester.widget<Switch>(firstSwitch).value;

      expect(updatedValue, isNot(initialValue));
    });
  });

  group('BigFoot recommendations and offline maps', () {
    testWidgets('T13: Recommendation screen opens', (tester) async {
      await launchApp(tester, seedTrail: true);

      await tapVisible(tester, find.text('AI Trail Recommendations'));

      expect(find.byType(RecommendationScreen), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('T14: Offline map screen opens', (tester) async {
      await launchApp(tester, seedTrail: true);

      await tapVisible(tester, find.text('View Offline Map'));

      expect(find.byType(OfflineMapScreen), findsOneWidget);

      expect(find.text('Offline Trail Map'), findsOneWidget);

      expect(find.text('Illustrative Trail Map'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('T15: Back navigation returns to dashboard', (tester) async {
      await launchApp(tester, seedTrail: true);

      await tapVisible(tester, find.text('View Offline Map'));

      expect(find.byType(OfflineMapScreen), findsOneWidget);

      await tester.pageBack();

      await settleApp(tester);

      expect(find.byType(OfflineMapScreen), findsNothing);

      expect(find.byType(DashboardScreen), findsOneWidget);

      expect(find.text('Hi, Adventurer!'), findsOneWidget);
    });
  });
}
