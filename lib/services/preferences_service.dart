import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_preferences.dart';

class PreferencesService {
  static const String _themeKey = 'theme_mode';
  static const String _nameKey = 'adventurer_name';

  static const String _experienceKey = 'experience_level';

  static const String _difficultyKey = 'preferred_difficulty';

  static const String _minutesKey = 'available_minutes';

  static const String _wetTrailsKey = 'avoid_wet_trails';

  static const String _privacyKey = 'private_profile';

  static const String _contactNameKey = 'emergency_contact_name';

  static const String _contactPhoneKey = 'emergency_contact_phone';

  Future<UserPreferences> loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();

    const defaults = UserPreferences();

    final experience = prefs.getString(_experienceKey);

    final difficulty = prefs.getString(_difficultyKey);

    final minutes = prefs.getInt(_minutesKey) ?? defaults.availableMinutes;

    final theme = prefs.getString(_themeKey);

    return UserPreferences(
      themeMode: ['light', 'dark', 'system'].contains(theme)
          ? theme! : defaults.themeMode,
      adventurerName: prefs.getString(_nameKey) ?? defaults.adventurerName,

      experienceLevel:
          ['Beginner', 'Intermediate', 'Advanced'].contains(experience)
          ? experience!
          : defaults.experienceLevel,

      preferredDifficulty:
          ['Easy', 'Moderate', 'Hard', 'Any'].contains(difficulty)
          ? difficulty!
          : defaults.preferredDifficulty,

      availableMinutes: minutes.clamp(30, 360).toInt(),

      avoidWetTrails: prefs.getBool(_wetTrailsKey) ?? defaults.avoidWetTrails,

      privateProfile: prefs.getBool(_privacyKey) ?? defaults.privateProfile,

      emergencyContactName: prefs.getString(_contactNameKey) ?? '',

      emergencyContactPhone: prefs.getString(_contactPhoneKey) ?? '',
    );
  }

  Future<void> savePreferences(UserPreferences settings) async {
    final prefs = await SharedPreferences.getInstance();

    final results = await Future.wait<bool>([
      prefs.setString(_themeKey, settings.themeMode),
      prefs.setString(_nameKey, settings.adventurerName),

      prefs.setString(_experienceKey, settings.experienceLevel),

      prefs.setString(_difficultyKey, settings.preferredDifficulty),

      prefs.setInt(_minutesKey, settings.availableMinutes),

      prefs.setBool(_wetTrailsKey, settings.avoidWetTrails),

      prefs.setBool(_privacyKey, settings.privateProfile),

      prefs.setString(_contactNameKey, settings.emergencyContactName),

      prefs.setString(_contactPhoneKey, settings.emergencyContactPhone),
    ]);

    if (results.any((result) => !result)) {
      throw StateError('Unable to save all preferences.');
    }
  }

  Future<void> resetPreferences() async {
    await savePreferences(const UserPreferences());
  }
}
