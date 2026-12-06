import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bigfoot/models/active_hike.dart';
import 'package:bigfoot/services/active_hike_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ActiveHikeService service;

  const sampleHike = ActiveHike(
    trailId: 1,
    elapsedSeconds: 120,
    distanceMeters: 500,
    elevationMeters: 25,
    startedAt: '2026-12-03T15:00:00Z',
    updatedAt: '2026-12-03T15:02:00Z',
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});

    service = ActiveHikeService();
  });

  test('No active hike initially exists', () async {
    expect(await service.hasActiveHike(), isFalse);

    expect(await service.loadActiveHike(), isNull);
  });

  test('Active hike saves successfully', () async {
    await service.saveActiveHike(sampleHike);

    expect(await service.hasActiveHike(), isTrue);
  });

  test('Saved hike values restore correctly', () async {
    await service.saveActiveHike(sampleHike);

    final restored = await service.loadActiveHike();

    expect(restored, isNotNull);
    expect(restored!.trailId, 1);
    expect(restored.elapsedSeconds, 120);
    expect(restored.distanceMeters, 500);
    expect(restored.elevationMeters, 25);

    expect(restored.startedAt, sampleHike.startedAt);

    expect(restored.updatedAt, sampleHike.updatedAt);
  });

  test('Active hike can be cleared', () async {
    await service.saveActiveHike(sampleHike);

    await service.clearActiveHike();

    expect(await service.hasActiveHike(), isFalse);

    expect(await service.loadActiveHike(), isNull);
  });

  test('Invalid hike data is rejected', () async {
    const invalidHike = ActiveHike(
      trailId: 1,
      elapsedSeconds: -10,
      distanceMeters: 500,
      elevationMeters: 25,
      startedAt: '2026-12-03T15:00:00Z',
      updatedAt: '2026-12-03T15:02:00Z',
    );

    await expectLater(service.saveActiveHike(invalidHike), throwsArgumentError);

    expect(await service.hasActiveHike(), isFalse);
  });

  test('Corrupted saved data is rejected', () async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('bigfoot_active_hike', 'invalid json');

    await expectLater(service.loadActiveHike(), throwsFormatException);
  });

  test('Clearing hike preserves other settings', () async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('adventurer_name', 'BigFoot Explorer');

    await prefs.setStringList('unlocked_achievements', ['first_adventure']);

    await service.saveActiveHike(sampleHike);

    await service.clearActiveHike();

    expect(prefs.getString('adventurer_name'), 'BigFoot Explorer');

    expect(prefs.getStringList('unlocked_achievements'), ['first_adventure']);
  });
}
