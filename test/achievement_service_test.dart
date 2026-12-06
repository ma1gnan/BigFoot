import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bigfoot/models/hike_record.dart';
import 'package:bigfoot/services/achievement_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final service = AchievementService();

  HikeRecord createHike({
    int? id,
    int trailId = 1,
    double distance = 1.0,
    double elevationGain = 100.0,
    int durationSeconds = 1800,
  }) {
    return HikeRecord(
      id: id,
      trailId: trailId,
      distance: distance,
      durationSeconds: durationSeconds,
      elevationGain: elevationGain,
      completedAt: '2026-12-05T13:00:00Z',
      notes: '',
      rating: 0,
    );
  }

  bool isUnlocked(List<Achievement> achievements, String id) {
    return achievements
        .firstWhere((achievement) => achievement.id == id)
        .unlocked;
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('BigFoot achievement system', () {
    test('T13: Empty history keeps all achievements locked', () async {
      final achievements = await service.evaluate(<HikeRecord>[]);

      expect(achievements.length, 5);

      expect(
        achievements.every((achievement) => !achievement.unlocked),
        isTrue,
      );
    });

    test('T14: First Adventure unlocks after one hike', () async {
      final achievements = await service.evaluate([createHike()]);

      expect(isUnlocked(achievements, 'first_adventure'), isTrue);

      expect(
        achievements.where((achievement) => achievement.unlocked).length,
        1,
      );
    });

    test('T15: Distance below five miles stays locked', () async {
      final achievements = await service.evaluate([createHike(distance: 4.99)]);

      expect(isUnlocked(achievements, 'mile_explorer'), isFalse);
    });

    test('T16: Five total miles unlock Mile Explorer', () async {
      final achievements = await service.evaluate([
        createHike(id: 1, distance: 2.0),
        createHike(id: 2, distance: 3.0),
      ]);

      expect(isUnlocked(achievements, 'mile_explorer'), isTrue);
    });

    test('T17: Elevation below threshold stays locked', () async {
      final achievements = await service.evaluate([
        createHike(elevationGain: 999.0),
      ]);

      expect(isUnlocked(achievements, 'mountain_climber'), isFalse);
    });

    test('T18: 1000 total feet unlock Mountain Climber', () async {
      final achievements = await service.evaluate([
        createHike(id: 1, elevationGain: 400.0),
        createHike(id: 2, elevationGain: 600.0),
      ]);

      expect(isUnlocked(achievements, 'mountain_climber'), isTrue);
    });

    test(
      'T19: Repeated hikes on one trail do not unlock Trail Explorer',
      () async {
        final hikes = List.generate(
          5,
          (index) => createHike(id: index + 1, trailId: 1),
        );

        final achievements = await service.evaluate(hikes);

        expect(isUnlocked(achievements, 'trail_explorer'), isFalse);
      },
    );

    test('T20: Three distinct trails unlock Trail Explorer', () async {
      final achievements = await service.evaluate([
        createHike(id: 1, trailId: 1),
        createHike(id: 2, trailId: 2),
        createHike(id: 3, trailId: 3),
      ]);

      expect(isUnlocked(achievements, 'trail_explorer'), isTrue);
    });

    test('T21: Nine hikes do not unlock BigFoot Legend', () async {
      final hikes = List.generate(9, (index) => createHike(id: index + 1));

      final achievements = await service.evaluate(hikes);

      expect(isUnlocked(achievements, 'bigfoot_legend'), isFalse);
    });

    test('T22: Ten hikes unlock BigFoot Legend', () async {
      final hikes = List.generate(10, (index) => createHike(id: index + 1));

      final achievements = await service.evaluate(hikes);

      expect(isUnlocked(achievements, 'bigfoot_legend'), isTrue);
    });

    test('T23: Repeated evaluations do not duplicate achievements', () async {
      final hikes = List.generate(
        10,
        (index) => createHike(
          id: index + 1,
          trailId: (index % 3) + 1,
          distance: 1.0,
          elevationGain: 100.0,
        ),
      );

      await service.evaluate(hikes);
      await service.evaluate(hikes);

      final achievements = await service.evaluate(hikes);

      final prefs = await SharedPreferences.getInstance();

      final storedIds = prefs.getStringList('unlocked_achievements') ?? [];

      expect(achievements.length, 5);

      expect(achievements.every((achievement) => achievement.unlocked), isTrue);

      expect(storedIds.length, 5);
      expect(storedIds.toSet().length, 5);

      expect(
        storedIds,
        unorderedEquals([
          'first_adventure',
          'mile_explorer',
          'mountain_climber',
          'trail_explorer',
          'bigfoot_legend',
        ]),
      );
    });

    test('T24: Unlocked achievements survive history deletion', () async {
      final hikes = List.generate(
        10,
        (index) => createHike(
          id: index + 1,
          trailId: (index % 3) + 1,
          distance: 1.0,
          elevationGain: 100.0,
        ),
      );

      final beforeDeletion = await service.evaluate(hikes);

      expect(
        beforeDeletion.every((achievement) => achievement.unlocked),
        isTrue,
      );

      final newService = AchievementService();

      final afterDeletion = await newService.evaluate(<HikeRecord>[]);

      expect(
        afterDeletion.every((achievement) => achievement.unlocked),
        isTrue,
      );

      final prefs = await SharedPreferences.getInstance();

      final storedIds = prefs.getStringList('unlocked_achievements') ?? [];

      expect(storedIds.length, 5);
      expect(storedIds.toSet().length, 5);
    });
  });
}
