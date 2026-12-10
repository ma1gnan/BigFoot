import 'package:flutter_test/flutter_test.dart';

import 'package:bigfoot/models/trail.dart';
import 'package:bigfoot/models/user_preferences.dart';
import 'package:bigfoot/services/recommendation_service.dart';

void main() {
  final service = RecommendationService();

  Trail createTrail({
    required int id,
    required String name,
    required double distance,
    required String difficulty,
    required String terrain,
    required int minutes,
    required String condition,
  }) {
    return Trail(
      id: id,
      name: name,
      distance: distance,
      difficulty: difficulty,
      terrain: terrain,
      estimatedMinutes: minutes,
      condition: condition,
      notes: '',
      updatedAt: '2026-12-05T12:00:00Z',
    );
  }

  final lake = createTrail(
    id: 1,
    name: 'Lake Trail',
    distance: 2.5,
    difficulty: 'Easy',
    terrain: 'Lakeside',
    minutes: 60,
    condition: 'Dry',
  );

  final mountain = createTrail(
    id: 2,
    name: 'Stone Mountain Loop',
    distance: 5.2,
    difficulty: 'Moderate',
    terrain: 'Rocky',
    minutes: 120,
    condition: 'Dry',
  );

  final pine = createTrail(
    id: 3,
    name: 'Pine Ridge Trail',
    distance: 7.8,
    difficulty: 'Hard',
    terrain: 'Mountain',
    minutes: 240,
    condition: 'Wet',
  );

  final trails = [lake, mountain, pine];

  group('BigFoot recommendation engine', () {
    test('T1: Normal recommendation case', () {
      const preferences = UserPreferences(
        experienceLevel: 'Intermediate',
        preferredDifficulty: 'Moderate',
        availableMinutes: 150,
        avoidWetTrails: true,
      );

      final result = service.recommend(trails, preferences);

      expect(result.recommendations.length, 2);
      expect(result.recommendations.first.trail.name, 'Stone Mountain Loop');
      expect(result.recommendations.first.score, 100);
      expect(result.recommendations[1].score, 75);
      expect(result.excludedTrails.length, 1);
    });

    test('T2: Exact time boundary is accepted', () {
      const preferences = UserPreferences(
        experienceLevel: 'Beginner',
        preferredDifficulty: 'Easy',
        availableMinutes: 60,
        avoidWetTrails: true,
      );

      final result = service.recommend(trails, preferences);

      expect(result.recommendations.length, 1);
      expect(result.recommendations.first.trail.name, 'Lake Trail');
      expect(result.recommendations.first.score, 100);
    });

    test('T3: No suitable trails', () {
      const preferences = UserPreferences(
        experienceLevel: 'Beginner',
        preferredDifficulty: 'Easy',
        availableMinutes: 30,
        avoidWetTrails: true,
      );

      final result = service.recommend(trails, preferences);

      expect(result.recommendations, isEmpty);
      expect(result.excludedTrails.length, 3);
      expect(result.baselineTrail?.name, 'Lake Trail');
    });

    test('T4: Conflicting difficulty preference', () {
      const preferences = UserPreferences(
        experienceLevel: 'Beginner',
        preferredDifficulty: 'Hard',
        availableMinutes: 360,
        avoidWetTrails: false,
      );

      final result = service.recommend(trails, preferences);

      expect(result.recommendations.length, 1);
      expect(result.recommendations.first.trail.name, 'Lake Trail');
      expect(result.recommendations.first.score, 85);
    });

    test('T5: Recommendation differs from baseline', () {
      const preferences = UserPreferences(
        experienceLevel: 'Advanced',
        preferredDifficulty: 'Hard',
        availableMinutes: 360,
        avoidWetTrails: false,
      );

      final result = service.recommend(trails, preferences);

      expect(result.recommendations.length, 3);
      expect(result.recommendations.first.trail.name, 'Pine Ridge Trail');
      expect(result.recommendations.first.score, 93);
      expect(result.baselineTrail?.name, 'Lake Trail');
    });

    test('T6: Empty trail dataset', () {
      const preferences = UserPreferences();

      final result = service.recommend(<Trail>[], preferences);

      expect(result.recommendations, isEmpty);
      expect(result.excludedTrails, isEmpty);
      expect(result.baselineTrail, isNull);
    });

    test('T7: Hazardous trails are excluded', () {
      final hazardous = createTrail(
        id: 4,
        name: 'Hazardous Test Trail',
        distance: 0.5,
        difficulty: 'Easy',
        terrain: 'Rocky',
        minutes: 30,
        condition: 'Hazardous',
      );

      const preferences = UserPreferences(
        experienceLevel: 'Advanced',
        preferredDifficulty: 'Any',
        availableMinutes: 360,
        avoidWetTrails: false,
      );

      final result = service.recommend([hazardous], preferences);

      expect(result.recommendations, isEmpty);
      expect(result.excludedTrails.length, 1);
    });

    test('T8: Wet trails are excluded when requested', () {
      const preferences = UserPreferences(
        experienceLevel: 'Advanced',
        preferredDifficulty: 'Any',
        availableMinutes: 360,
        avoidWetTrails: true,
      );

      final result = service.recommend(trails, preferences);

      expect(
        result.recommendations.any((item) => item.trail.id == pine.id),
        isFalse,
      );

      expect(result.excludedTrails.length, 1);
    });

    test('T9: Unknown conditions generate a warning', () {
      final unknown = createTrail(
        id: 5,
        name: 'Unknown Condition Trail',
        distance: 1.0,
        difficulty: 'Easy',
        terrain: 'Forest',
        minutes: 30,
        condition: 'Unknown',
      );

      const preferences = UserPreferences(
        experienceLevel: 'Beginner',
        preferredDifficulty: 'Easy',
        availableMinutes: 60,
      );

      final result = service.recommend([unknown], preferences);

      expect(result.recommendations.length, 1);
      expect(result.recommendations.first.warnings, isNotEmpty);
      expect(result.recommendations.first.score, 90);
    });

    test('T10: Invalid available time is rejected', () {
      const preferences = UserPreferences(availableMinutes: -10);

      expect(() => service.recommend(trails, preferences), throwsArgumentError);
    });

    test('T11: Equal scores favor shorter trails', () {
      const preferences = UserPreferences(
        experienceLevel: 'Advanced',
        preferredDifficulty: 'Hard',
        availableMinutes: 360,
        avoidWetTrails: false,
      );

      final result = service.recommend(trails, preferences);

      expect(result.recommendations[1].score, result.recommendations[2].score);

      expect(result.recommendations[1].trail.name, 'Lake Trail');

      expect(result.recommendations[2].trail.name, 'Stone Mountain Loop');
    });

    test('T12: Invalid trail distance is excluded', () {
      final invalid = createTrail(
        id: 6,
        name: 'Invalid Distance Trail',
        distance: -2.0,
        difficulty: 'Easy',
        terrain: 'Forest',
        minutes: 30,
        condition: 'Dry',
      );

      const preferences = UserPreferences();

      final result = service.recommend([invalid], preferences);

      expect(result.recommendations, isEmpty);
      expect(result.excludedTrails.length, 1);
      expect(result.baselineTrail, isNull);
    });
  });
}
