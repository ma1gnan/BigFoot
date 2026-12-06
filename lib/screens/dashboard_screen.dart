import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/trail.dart';
import 'trail_form_screen.dart';
import 'recommendation_screen.dart';
import 'offline_map_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _database = DatabaseHelper.instance;

  List<Trail> _trails = [];

  String _difficultyFilter = 'All';

  int _totalHikes = 0;
  double _totalDistance = 0;
  double _totalElevation = 0;

  bool _loading = true;
  bool _deleting = false;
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
      final totalHikes = await _database.getTotalHikes();
      final totalDistance = await _database.getTotalDistance();
      final totalElevation = await _database.getTotalElevation();

      if (!mounted) return;

      setState(() {
        _trails = trails;
        _totalHikes = totalHikes;
        _totalDistance = totalDistance;
        _totalElevation = totalElevation;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = 'Unable to load trails.';
        _loading = false;
      });

      debugPrint('Dashboard error: $error');
    }
  }

  List<Trail> get _filteredTrails {
    if (_difficultyFilter == 'All') {
      return _trails;
    }

    return _trails.where((trail) {
      return trail.difficulty == _difficultyFilter;
    }).toList();
  }

  Future<void> _openTrailForm({Trail? trail}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) {
          return Scaffold(
            appBar: AppBar(
              title: Text(trail == null ? 'Add Trail' : 'Edit Trail'),
            ),
            body: SafeArea(child: TrailFormScreen(trail: trail)),
          );
        },
      ),
    );

    if (!mounted) return;

    if (saved == true) {
      await _loadData();
    }
  }

  Future<void> _deleteTrail(Trail trail) async {
    if (_deleting || trail.id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Trail?'),
          content: Text(
            'Are you sure you want to delete '
            '${trail.name}?\n\n'
            'All hiking records linked to this trail '
            'will also be deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    setState(() {
      _deleting = true;
    });

    try {
      final deleted = await _database.deleteTrail(trail.id!);

      if (deleted == 0) {
        throw StateError('Trail no longer exists.');
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Trail deleted successfully!')),
      );

      await _loadData();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Unable to delete trail.')));

      debugPrint('Delete trail error: $error');
    } finally {
      if (mounted) {
        setState(() {
          _deleting = false;
        });
      }
    }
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
              onPressed: _loadData,
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    final visibleTrails = _filteredTrails;

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Hi, Adventurer!',
            style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 6),

          const Text('Your next adventure starts here.'),

          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: StatCard(
                  icon: Icons.directions_walk,
                  value: '$_totalHikes',
                  label: 'Completed Hikes',
                ),
              ),
              Expanded(
                child: StatCard(
                  icon: Icons.route,
                  value: '${_totalDistance.toStringAsFixed(1)} mi',
                  label: 'Total Distance',
                ),
              ),
            ],
          ),

          Row(
            children: [
              Expanded(
                child: StatCard(
                  icon: Icons.terrain,
                  value: '${_totalElevation.toStringAsFixed(0)} ft',
                  label: 'Elevation Gain',
                ),
              ),
              Expanded(
                child: StatCard(
                  icon: Icons.landscape,
                  value: '${_trails.length}',
                  label: 'Saved Trails',
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          ElevatedButton.icon(
            onPressed: () => _openTrailForm(),
            icon: const Icon(Icons.add_location_alt),
            label: const Text('Add Trail'),
          ),

          const SizedBox(height: 12),

          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const RecommendationScreen(),
                ),
              );
            },
            icon: const Icon(Icons.auto_awesome),
            label: const Text('AI Trail Recommendations'),
          ),

          const SizedBox(height: 12),

          const Text(
            'Explore Trails',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            initialValue: _difficultyFilter,
            decoration: const InputDecoration(
              labelText: 'Filter by difficulty',
              prefixIcon: Icon(Icons.filter_list),
            ),
            items: ['All', 'Easy', 'Moderate', 'Hard'].map((value) {
              return DropdownMenuItem(value: value, child: Text(value));
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  _difficultyFilter = value;
                });
              }
            },
          ),

          const SizedBox(height: 16),

          if (visibleTrails.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(
                    Icons.landscape_outlined,
                    size: 65,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _trails.isEmpty
                        ? 'No trails saved yet.'
                        : 'No trails match this filter.',
                    style: const TextStyle(fontSize: 17),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _trails.isEmpty
                        ? 'Add your first hiking trail!'
                        : 'Try selecting another difficulty.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

          ...visibleTrails.map((trail) {
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.landscape,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            trail.name,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Chip(
                          label: Text(
                            '${trail.distance.toStringAsFixed(1)} mi',
                          ),
                        ),
                        Chip(label: Text(trail.difficulty)),
                        Chip(label: Text(trail.terrain)),
                      ],
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Estimated time: '
                      '${trail.estimatedMinutes} min',
                    ),

                    Text('Condition: ${trail.condition}'),

                    if (trail.notes.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(trail.notes),
                    ],

                    const SizedBox(height: 12),

                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) =>
                                OfflineMapScreen(trail: trail),
                          ),
                        );
                      },
                      icon: const Icon(Icons.map_outlined),
                      label: const Text('View Offline Map'),
                    ),

                    const SizedBox(height: 8),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        IconButton(
                          tooltip: 'Edit trail',
                          onPressed: _deleting
                              ? null
                              : () => _openTrailForm(trail: trail),
                          icon: const Icon(Icons.edit),
                        ),
                        IconButton(
                          tooltip: 'Delete trail',
                          onPressed: _deleting
                              ? null
                              : () => _deleteTrail(trail),
                          icon: const Icon(Icons.delete, color: Colors.red),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const StatCard({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, size: 30, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 8),
            Text(
              value,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(label, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
