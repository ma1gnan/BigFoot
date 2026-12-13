class UserPreferences {
  final String themeMode;
  final String adventurerName;
  final String experienceLevel;
  final String preferredDifficulty;
  final int availableMinutes;
  final bool avoidWetTrails;
  final bool privateProfile;
  final String emergencyContactName;
  final String emergencyContactPhone;

  const UserPreferences({
    this.themeMode = 'light',
    this.adventurerName = 'Adventurer',
    this.experienceLevel = 'Beginner',
    this.preferredDifficulty = 'Easy',
    this.availableMinutes = 60,
    this.avoidWetTrails = true,
    this.privateProfile = true,
    this.emergencyContactName = '',
    this.emergencyContactPhone = '',
  });
}
