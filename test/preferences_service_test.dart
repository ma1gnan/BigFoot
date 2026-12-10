import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bigfoot/models/user_preferences.dart';
import 'package:bigfoot/services/preferences_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final service = PreferencesService();

  void expectDefaults(UserPreferences settings) {
    expect(settings.adventurerName, 'Adventurer');
    expect(settings.experienceLevel, 'Beginner');
    expect(settings.preferredDifficulty, 'Easy');
    expect(settings.availableMinutes, 60);
    expect(settings.avoidWetTrails, isTrue);
    expect(settings.privateProfile, isTrue);
    expect(settings.emergencyContactName, isEmpty);
    expect(settings.emergencyContactPhone, isEmpty);
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('BigFoot profile settings', () {
    test('T1: Load default profile settings', () async {
      final settings = await service.loadPreferences();

      expectDefaults(settings);
    });

    test('T2: Save and retrieve adventurer name', () async {
      const settings = UserPreferences(adventurerName: 'BigFoot Explorer');

      await service.savePreferences(settings);

      final restored = await service.loadPreferences();

      expect(restored.adventurerName, 'BigFoot Explorer');
    });

    test('T3: Save and retrieve experience level', () async {
      const settings = UserPreferences(experienceLevel: 'Advanced');

      await service.savePreferences(settings);

      final restored = await service.loadPreferences();

      expect(restored.experienceLevel, 'Advanced');
    });

    test('T4: Save and retrieve preferred difficulty', () async {
      const settings = UserPreferences(preferredDifficulty: 'Moderate');

      await service.savePreferences(settings);

      final restored = await service.loadPreferences();

      expect(restored.preferredDifficulty, 'Moderate');
    });

    test('T5: Save and retrieve available hiking time', () async {
      const settings = UserPreferences(availableMinutes: 150);

      await service.savePreferences(settings);

      final restored = await service.loadPreferences();

      expect(restored.availableMinutes, 150);
    });

    test('T6: Preserve wet trail preference', () async {
      const settings = UserPreferences(avoidWetTrails: false);

      await service.savePreferences(settings);

      final restored = await service.loadPreferences();

      expect(restored.avoidWetTrails, isFalse);
    });

    test('T7: Preserve profile privacy preference', () async {
      const settings = UserPreferences(privateProfile: false);

      await service.savePreferences(settings);

      final restored = await service.loadPreferences();

      expect(restored.privateProfile, isFalse);
    });

    test('T8: Save and retrieve emergency contact', () async {
      const settings = UserPreferences(
        emergencyContactName: 'Test Contact',
        emergencyContactPhone: '404-555-0100',
      );

      await service.savePreferences(settings);

      final restored = await service.loadPreferences();

      expect(restored.emergencyContactName, 'Test Contact');

      expect(restored.emergencyContactPhone, '404-555-0100');
    });

    test('T9: Invalid experience uses default', () async {
      SharedPreferences.setMockInitialValues({'experience_level': 'Expert'});

      final restored = await service.loadPreferences();

      expect(restored.experienceLevel, 'Beginner');
    });

    test('T10: Invalid difficulty uses default', () async {
      SharedPreferences.setMockInitialValues({
        'preferred_difficulty': 'Extreme',
      });

      final restored = await service.loadPreferences();

      expect(restored.preferredDifficulty, 'Easy');
    });

    test('T11: Available time is clamped to valid range', () async {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setInt('available_minutes', -10);

      final minimum = await service.loadPreferences();

      expect(minimum.availableMinutes, 30);

      await prefs.setInt('available_minutes', 500);

      final maximum = await service.loadPreferences();

      expect(maximum.availableMinutes, 360);

      await prefs.setInt('available_minutes', 30);

      final lowerBoundary = await service.loadPreferences();

      expect(lowerBoundary.availableMinutes, 30);

      await prefs.setInt('available_minutes', 360);

      final upperBoundary = await service.loadPreferences();

      expect(upperBoundary.availableMinutes, 360);
    });

    test('T12: Reset profile without deleting other data', () async {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setStringList('unlocked_achievements', [
        'first_adventure',
        'mile_explorer',
      ]);

      const activeHikeData =
          '{"trailId":1,"elapsedSeconds":120,'
          '"distanceMeters":500.0,"elevationMeters":25.0,'
          '"startedAt":"2026-12-05T12:00:00Z",'
          '"updatedAt":"2026-12-05T12:02:00Z"}';

      await prefs.setString('bigfoot_active_hike', activeHikeData);

      const customSettings = UserPreferences(
        adventurerName: 'Custom Explorer',
        experienceLevel: 'Advanced',
        preferredDifficulty: 'Hard',
        availableMinutes: 240,
        avoidWetTrails: false,
        privateProfile: false,
        emergencyContactName: 'Test Contact',
        emergencyContactPhone: '404-555-0100',
      );

      await service.savePreferences(customSettings);

      final beforeReset = await service.loadPreferences();

      expect(beforeReset.adventurerName, 'Custom Explorer');

      await service.resetPreferences();

      final restored = await service.loadPreferences();

      expectDefaults(restored);

      expect(prefs.getStringList('unlocked_achievements'), [
        'first_adventure',
        'mile_explorer',
      ]);

      expect(prefs.getString('bigfoot_active_hike'), activeHikeData);
    });
  });
}
