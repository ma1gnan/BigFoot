
import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/trail.dart';
import '../models/trail_recommendation.dart';
import '../models/user_preferences.dart';
import '../services/preferences_service.dart';
import '../services/recommendation_service.dart';

class RecommendationScreen extends StatefulWidget {
  const RecommendationScreen({super.key});

  @override
  State<RecommendationScreen> createState() =>
      _RecommendationScreenState();
}

class _RecommendationScreenState
    extends State<RecommendationScreen> {
  final _database = DatabaseHelper.instance;

  final _preferencesService =
      PreferencesService();

  final _recommendationService =
      RecommendationService();

  List<Trail> _trails = [];

  UserPreferences _savedPreferences =
      const UserPreferences();

  RecommendationResult? _result;

  String _experience = 'Beginner';
  String _difficulty = 'Easy';

  double _minutes = 60;

  bool _avoidWet = true;
  bool _loading = true;
  bool _overridden = false;

  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final trails = await _database.getTrails();

      final preferences =
          await _preferencesService.loadPreferences();

      if (!mounted) return;

      setState(() {
        _trails = trails;
        _savedPreferences = preferences;

        _applySavedPreferences();

        _loading = false;
      });

      _generateRecommendations();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error =
            'Unable to load recommendation data.';
      });

      debugPrint(
        'Recommendation loading error: $error',
      );
    }
  }

  void _applySavedPreferences() {
    _experience =
        _savedPreferences.experienceLevel;

    _difficulty =
        _savedPreferences.preferredDifficulty;

    _minutes = _savedPreferences
        .availableMinutes.toDouble();

    _avoidWet =
        _savedPreferences.avoidWetTrails;

    _overridden = false;
  }

  void _generateRecommendations() {
    final preferences = UserPreferences(
      experienceLevel: _experience,
      preferredDifficulty: _difficulty,
      availableMinutes: _minutes.round(),
      avoidWetTrails: _avoidWet,
    );

    try {
      final result =
          _recommendationService.recommend(
        _trails,
        preferences,
      );

      setState(() {
        _result = result;
        _error = null;
      });

      debugPrint(
        'BigFoot recommendation results:',
      );

      for (final item in result.recommendations) {
        debugPrint(
          '${item.trail.name}: '
          '${item.score}/100',
        );
      }

      debugPrint(
        'Excluded trails: '
        '${result.excludedTrails.length}',
      );

      debugPrint(
        'Baseline: '
        '${result.baselineTrail?.name ?? "None"}',
      );
    } catch (error) {
      setState(() {
        _result = null;
        _error =
            'Invalid recommendation preferences.';
      });
    }
  }

  void _changePreferences(VoidCallback change) {
    setState(() {
      change();

      _overridden =
          _experience !=
              _savedPreferences.experienceLevel ||
          _difficulty !=
              _savedPreferences.preferredDifficulty ||
          _minutes.round() !=
              _savedPreferences.availableMinutes ||
          _avoidWet !=
              _savedPreferences.avoidWetTrails;

      // Clear old results when inputs change.
      _result = null;
    });
  }

  void _restoreSavedPreferences() {
    setState(() {
      _applySavedPreferences();
    });

    _generateRecommendations();
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 22,
        bottom: 12,
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _recommendationCard(
    TrailRecommendation recommendation,
    int index,
  ) {
    final trail = recommendation.trail;

    final primary =
        Theme.of(context).colorScheme.primary;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            if (index == 0) ...[
              Row(
                children: [
                  Icon(
                    Icons.auto_awesome,
                    color: primary,
                  ),

                  const SizedBox(width: 8),

                  Text(
                    'Top Recommendation',
                    style: TextStyle(
                      color: primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),
            ],

            Text(
              trail.name,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              '${recommendation.score}/100 '
              'Suitability Score',
              style: TextStyle(
                fontSize: 18,
                color: primary,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            LinearProgressIndicator(
              value: recommendation.score / 100,
              minHeight: 9,
              borderRadius: BorderRadius.circular(8),
            ),

            const SizedBox(height: 14),

            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Chip(
                  label: Text(trail.difficulty),
                ),

                Chip(
                  label: Text(
                    '${trail.distance.toStringAsFixed(1)} mi',
                  ),
                ),

                Chip(
                  label: Text(
                    '${trail.estimatedMinutes} min',
                  ),
                ),

                Chip(
                  label: Text(trail.condition),
                ),
              ],
            ),

            const Divider(height: 24),

            const Text(
              'Why this trail?',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            ...recommendation.reasons.map(
              (reason) => Padding(
                padding: const EdgeInsets.only(
                  bottom: 8,
                ),
                child: Row(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      color: Colors.green,
                      size: 19,
                    ),

                    const SizedBox(width: 8),

                    Expanded(
                      child: Text(reason),
                    ),
                  ],
                ),
              ),
            ),

            ...recommendation.warnings.map(
              (warning) => Padding(
                padding: const EdgeInsets.only(
                  top: 8,
                ),
                child: Row(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber,
                      color: Colors.orange.shade800,
                    ),

                    const SizedBox(width: 8),

                    Expanded(
                      child: Text(warning),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _baselineCard(
    RecommendationResult result,
  ) {
    final baseline = result.baselineTrail;

    if (baseline == null) {
      return const Card(
        child: ListTile(
          title: Text('No baseline available'),
          subtitle: Text(
            'Add a trail to compare methods.',
          ),
        ),
      );
    }

    final top = result.recommendations.isEmpty
        ? null
        : result.recommendations.first.trail;

    final sameTrail = top != null &&
        top.id == baseline.id;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            const Text(
              'Distance-only baseline',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            Text(
              baseline.name,
              style: const TextStyle(fontSize: 20),
            ),

            Text(
              '${baseline.distance.toStringAsFixed(1)} mi',
            ),

            const SizedBox(height: 10),

            const Text(
              'The baseline selects the shortest '
              'saved trail without considering '
              'experience, available time or '
              'trail conditions.',
            ),

            const Divider(height: 24),

            Text(
              top == null
                  ? 'The intelligent helper found '
                    'no suitable trail.'
                  : sameTrail
                      ? 'Both methods selected '
                        'the same trail.'
                      : 'The intelligent helper '
                        'selected ${top.name} '
                        'instead.',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary =
        Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'AI Trail Recommendations',
        ),
      ),

      body: _loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Icon(
                    Icons.auto_awesome,
                    size: 65,
                    color: primary,
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'Find Your Next Adventure',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Personalized recommendations '
                    'using your local hiking data.',
                    textAlign: TextAlign.center,
                  ),

                  _sectionTitle('Your Preferences'),

                  Text(
                    _overridden
                        ? 'Using temporary overrides'
                        : 'Using saved profile preferences',
                    style: TextStyle(
                      color: primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 14),

                  DropdownButtonFormField<String>(
                    key: ValueKey(_experience),
                    initialValue: _experience,
                    decoration: const InputDecoration(
                      labelText: 'Experience Level',
                    ),
                    items: [
                      'Beginner',
                      'Intermediate',
                      'Advanced',
                    ].map((value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value == null) return;

                      _changePreferences(() {
                        _experience = value;
                      });
                    },
                  ),

                  const SizedBox(height: 14),

                  DropdownButtonFormField<String>(
                    key: ValueKey(_difficulty),
                    initialValue: _difficulty,
                    decoration: const InputDecoration(
                      labelText:
                          'Preferred Difficulty',
                    ),
                    items: [
                      'Easy',
                      'Moderate',
                      'Hard',
                      'Any',
                    ].map((value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value == null) return;

                      _changePreferences(() {
                        _difficulty = value;
                      });
                    },
                  ),

                  const SizedBox(height: 20),

                  Text(
                    'Available time: '
                    '${_minutes.round()} minutes',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  Slider(
                    min: 30,
                    max: 360,
                    divisions: 22,
                    value: _minutes,
                    label:
                        '${_minutes.round()} min',
                    onChanged: (value) {
                      _changePreferences(() {
                        _minutes = value;
                      });
                    },
                  ),

                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Avoid Wet Trails',
                    ),
                    value: _avoidWet,
                    onChanged: (value) {
                      _changePreferences(() {
                        _avoidWet = value;
                      });
                    },
                  ),

                  ElevatedButton.icon(
                    onPressed:
                        _generateRecommendations,
                    icon: const Icon(
                      Icons.auto_awesome,
                    ),
                    label: const Text(
                      'Generate Recommendations',
                    ),
                  ),

                  const SizedBox(height: 8),

                  OutlinedButton.icon(
                    onPressed:
                        _restoreSavedPreferences,
                    icon: const Icon(Icons.restore),
                    label: const Text(
                      'Use Saved Preferences',
                    ),
                  ),

                  TextButton.icon(
                    onPressed: _loadData,
                    icon: const Icon(Icons.refresh),
                    label: const Text(
                      'Reload Trail Data',
                    ),
                  ),

                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: Colors.red,
                        ),
                      ),
                    ),

                  if (_result != null) ...[
                    _sectionTitle(
                      'Recommended Trails',
                    ),

                    if (_trails.isEmpty)
                      const Card(
                        child: ListTile(
                          leading: Icon(
                            Icons.landscape,
                          ),
                          title: Text(
                            'No trails available.',
                          ),
                          subtitle: Text(
                            'Add trails before '
                            'requesting recommendations.',
                          ),
                        ),
                      )
                    else if (_result!
                        .recommendations.isEmpty)
                      const Card(
                        child: ListTile(
                          leading: Icon(
                            Icons.search_off,
                          ),
                          title: Text(
                            'No suitable trails found.',
                          ),
                          subtitle: Text(
                            'Adjust your preferences '
                            'or add a suitable trail.',
                          ),
                        ),
                      ),

                    ..._result!.recommendations
                        .asMap()
                        .entries
                        .map(
                          (entry) =>
                              _recommendationCard(
                            entry.value,
                            entry.key,
                          ),
                        ),

                    if (_result!
                        .excludedTrails.isNotEmpty) ...[
                      _sectionTitle(
                        'Excluded Trails',
                      ),

                      ..._result!.excludedTrails.map(
                        (item) => Card(
                          child: ListTile(
                            leading: const Icon(
                              Icons.block,
                              color: Colors.red,
                            ),
                            title: Text(
                              item.trail.name,
                            ),
                            subtitle: Text(
                              item.reasons.join('\n'),
                            ),
                          ),
                        ),
                      ),
                    ],

                    _sectionTitle(
                      'Baseline Comparison',
                    ),

                    _baselineCard(_result!),
                  ],

                  const SizedBox(height: 24),

                  const Text(
                    'Recommendations are based on '
                    'locally stored information. '
                    'Scores do not guarantee safety. '
                    'Always verify current trail and '
                    'weather conditions before hiking.',
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    'Offline rule-based '
                    'recommendation engine',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
    );
  }
}
