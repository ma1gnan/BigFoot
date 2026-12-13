import 'package:flutter/material.dart';

import '../models/user_preferences.dart';
import '../services/preferences_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.onThemeChanged});
  final ValueChanged<String>? onThemeChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();

  final _preferencesService = PreferencesService();

  final _nameController = TextEditingController();

  final _contactNameController = TextEditingController();

  final _contactPhoneController = TextEditingController();

  String _themeMode = 'light';
  String _experienceLevel = 'Beginner';
  String _preferredDifficulty = 'Easy';

  double _availableMinutes = 60;

  bool _avoidWetTrails = true;
  bool _privateProfile = true;

  bool _loading = true;
  bool _saving = false;

  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final settings = await _preferencesService.loadPreferences();

      if (!mounted) return;

      setState(() {
        _applyPreferences(settings);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = 'Unable to load preferences.';
        _loading = false;
      });

      debugPrint('Preferences error: $error');
    }
  }

  void _applyPreferences(UserPreferences settings) {
    _themeMode = settings.themeMode;
    _nameController.text = settings.adventurerName;

    _experienceLevel = settings.experienceLevel;

    _preferredDifficulty = settings.preferredDifficulty;

    _availableMinutes = settings.availableMinutes.toDouble();

    _avoidWetTrails = settings.avoidWetTrails;

    _privateProfile = settings.privateProfile;

    _contactNameController.text = settings.emergencyContactName;

    _contactPhoneController.text = settings.emergencyContactPhone;
  }

  Future<void> _savePreferences() async {
    if (_saving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _saving = true;
    });

    final settings = UserPreferences(
      themeMode: _themeMode,
      adventurerName: _nameController.text.trim(),

      experienceLevel: _experienceLevel,

      preferredDifficulty: _preferredDifficulty,

      availableMinutes: _availableMinutes.round(),

      avoidWetTrails: _avoidWetTrails,

      privateProfile: _privateProfile,

      emergencyContactName: _contactNameController.text.trim(),

      emergencyContactPhone: _contactPhoneController.text.trim(),
    );

    try {
      await _preferencesService.savePreferences(settings);

      if (!mounted) return;

      widget.onThemeChanged?.call(settings.themeMode);
      _showMessage('Preferences saved successfully!');

      debugPrint('BigFoot preferences saved.');
      debugPrint('Experience: ${settings.experienceLevel}');
      debugPrint('Difficulty: ${settings.preferredDifficulty}');
      debugPrint('Available minutes: ${settings.availableMinutes}');
    } catch (error) {
      if (!mounted) return;

      _showMessage('Unable to save preferences.');

      debugPrint('Save preferences error: $error');
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  Future<void> _resetPreferences() async {
    if (_saving) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Reset Preferences?'),
          content: const Text(
            'Your profile and settings will '
            'return to their default values.\n\n'
            'Your trails, hiking history and '
            'achievements will not be deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) {
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      await _preferencesService.resetPreferences();

      if (!mounted) return;

      setState(() {
        _applyPreferences(const UserPreferences());
      });

      _formKey.currentState?.clearError();

      widget.onThemeChanged?.call('light');
      _showMessage('Default preferences restored.');
    } catch (error) {
      if (!mounted) return;

      _showMessage('Unable to reset preferences.');
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _contactNameController.dispose();
    _contactPhoneController.dispose();

    super.dispose();
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 12),
      child: Text(
        title,
        style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),

            const SizedBox(height: 12),

            ElevatedButton(
              onPressed: _loadPreferences,
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    final primary = Theme.of(context).colorScheme.primary;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CircleAvatar(
                radius: 42,
                backgroundColor: primary.withValues(alpha: 0.12),
                child: Icon(Icons.person, size: 48, color: primary),
              ),

              const SizedBox(height: 14),

              const Text(
                'Adventurer Profile',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 8),

              const Text(
                'Personalize your hiking experience.',
                textAlign: TextAlign.center,
              ),

              _sectionTitle('Appearance'),
              DropdownButtonFormField<String>(
                key: ValueKey('appearance-$_themeMode'),
                initialValue: _themeMode,
                decoration: const InputDecoration(
                  labelText: 'App Theme',
                  prefixIcon: Icon(Icons.brightness_6),
                ),
                items: const [
                  DropdownMenuItem(value: 'light', child: Text('Light Mode')),
                  DropdownMenuItem(value: 'dark', child: Text('Dark Mode')),
                  DropdownMenuItem(value: 'system', child: Text('System Default')),
                ],
                onChanged: _saving ? null : (value) {
                  if (value == null) return;
                  setState(() => _themeMode = value);
                },
              ),
              const SizedBox(height: 8),
              const Text('Select an appearance, then tap Save Preferences to apply it.'),

              _sectionTitle('Personal Information'),

              TextFormField(
                controller: _nameController,
                enabled: !_saving,
                maxLength: 50,
                decoration: const InputDecoration(
                  labelText: 'Adventurer Name',
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter an adventurer name.';
                  }

                  if (value.trim().length > 50) {
                    return 'Use 50 characters or fewer.';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                key: ValueKey(_experienceLevel),
                initialValue: _experienceLevel,
                decoration: const InputDecoration(
                  labelText: 'Experience Level',
                  prefixIcon: Icon(Icons.hiking),
                ),
                items: ['Beginner', 'Intermediate', 'Advanced'].map((level) {
                  return DropdownMenuItem<String>(
                    value: level,
                    child: Text(level),
                  );
                }).toList(),
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value == null) return;

                        setState(() {
                          _experienceLevel = value;
                        });
                      },
              ),

              _sectionTitle('Hiking Preferences'),

              DropdownButtonFormField<String>(
                key: ValueKey(_preferredDifficulty),
                initialValue: _preferredDifficulty,
                decoration: const InputDecoration(
                  labelText: 'Preferred Difficulty',
                  prefixIcon: Icon(Icons.terrain),
                ),
                items: ['Easy', 'Moderate', 'Hard', 'Any'].map((difficulty) {
                  return DropdownMenuItem<String>(
                    value: difficulty,
                    child: Text(difficulty),
                  );
                }).toList(),
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value == null) return;

                        setState(() {
                          _preferredDifficulty = value;
                        });
                      },
              ),

              const SizedBox(height: 20),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Available Hiking Time',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),

                          Text(
                            '${_availableMinutes.round()} min',
                            style: TextStyle(
                              color: primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),

                      Slider(
                        min: 30,
                        max: 360,
                        divisions: 22,
                        value: _availableMinutes,
                        label: '${_availableMinutes.round()} min',
                        onChanged: _saving
                            ? null
                            : (value) {
                                setState(() {
                                  _availableMinutes = value;
                                });
                              },
                      ),

                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [Text('30 min'), Text('6 hours')],
                      ),
                    ],
                  ),
                ),
              ),

              Card(
                child: SwitchListTile(
                  title: const Text('Avoid Wet Trails'),
                  subtitle: const Text(
                    'Use this preference when '
                    'ranking trail recommendations.',
                  ),
                  secondary: const Icon(Icons.water_drop_outlined),
                  value: _avoidWetTrails,
                  onChanged: _saving
                      ? null
                      : (value) {
                          setState(() {
                            _avoidWetTrails = value;
                          });
                        },
                ),
              ),

              const Card(
                child: ListTile(
                  leading: Icon(Icons.warning_amber_rounded),
                  title: Text('Hazardous Trails'),
                  subtitle: Text(
                    'Hazardous trails will be '
                    'excluded from recommendations.',
                  ),
                ),
              ),

              _sectionTitle('Privacy & Safety'),

              Card(
                child: SwitchListTile(
                  title: const Text('Private Profile'),
                  subtitle: const Text(
                    'Hide emergency contact details '
                    'from the profile summary.',
                  ),
                  secondary: const Icon(Icons.privacy_tip_outlined),
                  value: _privateProfile,
                  onChanged: _saving
                      ? null
                      : (value) {
                          setState(() {
                            _privateProfile = value;
                          });
                        },
                ),
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: _contactNameController,
                enabled: !_saving,
                maxLength: 50,
                decoration: const InputDecoration(
                  labelText: 'Emergency Contact Name',
                  prefixIcon: Icon(Icons.contact_phone_outlined),
                ),
                validator: (value) {
                  final name = value?.trim() ?? '';

                  if (name.isEmpty &&
                      _contactPhoneController.text.trim().isNotEmpty) {
                    return 'Enter a contact name.';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: _contactPhoneController,
                enabled: !_saving,
                keyboardType: TextInputType.phone,
                maxLength: 25,
                decoration: const InputDecoration(
                  labelText: 'Emergency Contact Phone',
                  prefixIcon: Icon(Icons.phone),
                ),
                validator: (value) {
                  final phone = value?.trim() ?? '';

                  if (phone.isEmpty) {
                    if (_contactNameController.text.trim().isNotEmpty) {
                      return 'Enter a phone number.';
                    }

                    return null;
                  }

                  final digits = phone.replaceAll(RegExp(r'\D'), '');

                  if (digits.length < 7 ||
                      digits.length > 15 ||
                      !RegExp(r'^\+?[0-9 ()\-]+$').hasMatch(phone)) {
                    return 'Enter a valid phone number.';
                  }

                  return null;
                },
              ),

              if (!_privateProfile)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Profile Summary',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),

                        const SizedBox(height: 8),

                        ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _contactNameController,
                          builder: (context, value, child) {
                            return Text('Contact: ${value.text}');
                          },
                        ),

                        ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _contactPhoneController,
                          builder: (context, value, child) {
                            return Text('Phone: ${value.text}');
                          },
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 24),

              ElevatedButton.icon(
                onPressed: _saving ? null : _savePreferences,
                icon: const Icon(Icons.save),
                label: Text(_saving ? 'Saving...' : 'Save Preferences'),
              ),

              const SizedBox(height: 12),

              OutlinedButton.icon(
                onPressed: _saving ? null : _resetPreferences,
                icon: const Icon(Icons.restart_alt),
                label: const Text('Reset to Defaults'),
              ),

              _sectionTitle('Local Storage'),

              const Card(
                child: ListTile(
                  leading: Icon(Icons.storage),
                  title: Text('Offline-first storage'),
                  subtitle: Text(
                    'Trails and hikes use SQLite. '
                    'Profile settings and achievements '
                    'use SharedPreferences.',
                  ),
                ),
              ),

              const SizedBox(height: 16),

              const Text(
                'BigFoot — Hiking & Outdoor '
                'Adventure Tracker',
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 8),

              const Text('Version 1.0', textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
