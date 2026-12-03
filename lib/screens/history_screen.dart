import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/hike_record.dart';
import '../services/achievement_service.dart';
import '../widgets/achievement_card.dart';
import 'hike_review_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _database = DatabaseHelper.instance;
  final _achievementService = AchievementService();

  List<HikeRecord> _hikes = [];
  List<Achievement> _achievements = [];

  Map<int, String> _trailNames = {};

  bool _loading = true;
  bool _deleting = false;

  String? _error;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final hikes = await _database.getHikes();
      final trails = await _database.getTrails();

      final achievements = await _achievementService.evaluate(hikes);

      final trailNames = <int, String>{
        for (final trail in trails)
          if (trail.id != null) trail.id!: trail.name,
      };

      if (!mounted) return;

      setState(() {
        _hikes = hikes;
        _trailNames = trailNames;
        _achievements = achievements;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = 'Unable to load hiking history.';
        _loading = false;
      });

      debugPrint('History error: $error');
    }
  }

  String _formatDuration(int seconds) {
    final duration = Duration(seconds: seconds);

    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final remainingSeconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours}h ${minutes}m '
          '${remainingSeconds}s';
    }

    return '${minutes}m ${remainingSeconds}s';
  }

  String _formatDate(String value) {
    final date = DateTime.tryParse(value)?.toLocal();

    if (date == null) {
      return 'Unknown date';
    }

    final month = date.month.toString().padLeft(2, '0');

    final day = date.day.toString().padLeft(2, '0');

    final hour = date.hour.toString().padLeft(2, '0');

    final minute = date.minute.toString().padLeft(2, '0');

    return '$month/$day/${date.year} '
        '$hour:$minute';
  }

  Future<void> _editReview(HikeRecord hike) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) {
          return HikeReviewScreen(
            hike: hike,
            trailName: _trailNames[hike.trailId] ?? 'Unknown Trail',
          );
        },
      ),
    );

    if (!mounted) return;

    if (saved == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Review saved successfully!')),
      );

      await _loadHistory();
    }
  }

  Future<void> _deleteHike(HikeRecord hike) async {
    if (_deleting || hike.id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Hike?'),
          content: const Text(
            'This hiking record and its review '
            'will be permanently deleted.\n\n'
            'The associated trail will remain saved.',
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
      final deleted = await _database.deleteHike(hike.id!);

      if (deleted == 0) {
        throw StateError('Hike no longer exists.');
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hike deleted successfully!')),
      );

      await _loadHistory();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Unable to delete hike.')));

      debugPrint('Delete hike error: $error');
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
              onPressed: _loadHistory,
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    final unlockedCount = _achievements
        .where((achievement) => achievement.unlocked)
        .length;

    final totalDistance = _hikes.fold<double>(
      0,
      (total, hike) => total + hike.distance,
    );

    return RefreshIndicator(
      onRefresh: _loadHistory,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Your Adventures',
            style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          const Text('Every trail tells a story.'),

          const SizedBox(height: 20),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      Text(
                        '${_hikes.length}',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text('Completed Hikes'),
                    ],
                  ),

                  Column(
                    children: [
                      Text(
                        '${totalDistance.toStringAsFixed(2)} mi',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text('Total Distance'),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Achievements',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ),

              Text(
                '$unlockedCount/${_achievements.length}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),

          const SizedBox(height: 12),

          SizedBox(
            height: 210,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _achievements.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                return AchievementCard(achievement: _achievements[index]);
              },
            ),
          ),

          const SizedBox(height: 24),

          const Text(
            'Hiking History',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 12),

          if (_hikes.isEmpty)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Column(
                children: [
                  Icon(Icons.history, size: 65, color: Colors.grey),

                  SizedBox(height: 12),

                  Text(
                    'No completed hikes yet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18),
                  ),

                  SizedBox(height: 8),

                  Text(
                    'Record your first adventure '
                    'using the Track tab.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

          ..._hikes.map((hike) {
            final trailName = _trailNames[hike.trailId] ?? 'Unknown Trail';

            return Card(
              margin: const EdgeInsets.only(bottom: 14),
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
                            trailName,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Completed: '
                      '${_formatDate(hike.completedAt)}',
                    ),

                    const Divider(height: 24),

                    Text(
                      'Distance: '
                      '${hike.distance.toStringAsFixed(2)} mi',
                    ),

                    const SizedBox(height: 6),

                    Text(
                      'Duration: '
                      '${_formatDuration(hike.durationSeconds)}',
                    ),

                    const SizedBox(height: 6),

                    Text(
                      'Elevation gain: '
                      '${hike.elevationGain.toStringAsFixed(0)} ft',
                    ),

                    const SizedBox(height: 12),

                    Row(
                      children: List.generate(
                        5,
                        (index) => Icon(
                          index < hike.rating ? Icons.star : Icons.star_border,
                          color: Colors.amber.shade700,
                          size: 24,
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      hike.notes.isEmpty ? 'No review added yet.' : hike.notes,
                    ),

                    const Divider(height: 24),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _deleting
                                ? null
                                : () => _editReview(hike),
                            icon: const Icon(Icons.edit),
                            label: Text(
                              hike.rating == 0 ? 'Add Review' : 'Edit Review',
                            ),
                          ),
                        ),

                        const SizedBox(width: 12),

                        IconButton(
                          tooltip: 'Delete hike',
                          onPressed: _deleting ? null : () => _deleteHike(hike),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                          ),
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
