import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../database/database_helper.dart';
import '../models/trail.dart';
import '../models/hike_record.dart';
import '../services/location_service.dart';
import '../models/active_hike.dart';
import '../services/active_hike_service.dart';

class HikeTrackerScreen extends StatefulWidget {
  const HikeTrackerScreen({super.key});

  @override
  State<HikeTrackerScreen> createState() => _HikeTrackerScreenState();
}

class _HikeTrackerScreenState extends State<HikeTrackerScreen>
    with WidgetsBindingObserver {
  final _database = DatabaseHelper.instance;
  final _locationService = LocationService();

  final _activeHikeService = ActiveHikeService();
  Timer? _saveTimer;
  String? _startedAt;
  String _storageStatus = 'No active hike saved';
  Future<void> _storageQueue = Future<void>.value();
  bool _completedPendingClear = false;
  bool _snapshotBlocked = false;

  Future<void> _enqueue(Future<void> Function() operation) {
    final next = _storageQueue.then((_) => operation());
    _storageQueue = next.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {},
    );
    return next;
  }

  Future<void> _saveProgress() async {
    if (!_isTracking ||
        _completedPendingClear ||
        _startedAt == null ||
        _selectedTrailId == null) {
      return;
    }
    final snapshot = ActiveHike(
      trailId: _selectedTrailId!,
      elapsedSeconds: _elapsed.inSeconds,
      distanceMeters: _distanceMeters,
      elevationMeters: _elevationMeters,
      startedAt: _startedAt!,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    try {
      await _enqueue(() => _activeHikeService.saveActiveHike(snapshot));
      if (mounted) {
        setState(
          () => _storageStatus =
              'Hike progress saved locally (${snapshot.elapsedSeconds}s)',
        );
      }
      debugPrint(
        'Active hike saved: ${snapshot.elapsedSeconds}s, ${snapshot.distanceMeters}m',
      );
    } catch (error) {
      if (mounted) {
        setState(
          () => _storageStatus = 'Progress save failed. Retry by pausing.',
        );
      }
      debugPrint('Active hike save error: $error');
    }
  }

  void _startAutoSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted && _isTracking && !_isPaused && !_busy) {
        unawaited(_saveProgress());
      }
    });
  }

  Future<void> _clearProgress() async {
    _saveTimer?.cancel();
    await _enqueue(_activeHikeService.clearActiveHike);
    if (mounted) {
      setState(() => _storageStatus = 'No active hike saved');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (_isTracking && !_busy && !_isPaused) {
        unawaited(_pauseHike());
      }
    }
  }

  List<Trail> _trails = [];
  int? _selectedTrailId;

  Timer? _timer;
  StreamSubscription<Position>? _positionSubscription;

  final Stopwatch _stopwatch = Stopwatch();
  int _restoredSeconds = 0;
  Duration get _elapsed =>
      Duration(seconds: _restoredSeconds) + _stopwatch.elapsed;

  Position? _previousPosition;

  double _distanceMeters = 0;
  double _elevationMeters = 0;

  bool _isTracking = false;
  bool _isPaused = false;
  bool _loading = true;
  bool _busy = false;

  String _status = 'Ready to start';

  double get _distanceMiles => _locationService.metersToMiles(_distanceMeters);

  double get _elevationFeet => _locationService.metersToFeet(_elevationMeters);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadTrails();
  }

  Future<void> _loadTrails() async {
    if (_isTracking || _busy) return;

    setState(() {
      _loading = true;
    });

    try {
      final trails = await _database.getTrails();
      ActiveHike? snapshot;
      String? problem;
      try {
        snapshot = await _activeHikeService.loadActiveHike();
        if (snapshot != null && await _alreadyCompleted(snapshot.startedAt)) {
          await _clearProgress();
          snapshot = null;
        }
        if (snapshot != null && !trails.any((t) => t.id == snapshot!.trailId)) {
          problem =
              'Saved trail no longer exists. Reset to discard the session.';
        }
      } catch (error) {
        problem = 'Unable to restore saved session. Refresh to retry or Reset to discard.';
        debugPrint('Restore error: $error');
      }
      if (!mounted) return;
      final restored = snapshot;
      setState(() {
        _trails = trails;
        _snapshotBlocked = problem != null;
        _selectedTrailId = trails.any((t) => t.id == _selectedTrailId)
            ? _selectedTrailId
            : (trails.isEmpty ? null : trails.first.id);
        _status = trails.isEmpty
            ? 'Add a trail before starting a hike.'
            : 'Ready to start';
        _storageStatus = problem ?? 'No active hike saved';
        if (restored != null && problem == null) {
          _selectedTrailId = restored.trailId;
          _startedAt = restored.startedAt;
          _restoredSeconds = restored.elapsedSeconds;
          _stopwatch.stop();
          _stopwatch.reset();
          _distanceMeters = restored.distanceMeters;
          _elevationMeters = restored.elevationMeters;
          _previousPosition = null;
          _isTracking = true;
          _isPaused = true;
          _status = 'Unfinished hike restored. Hike paused.';
          _storageStatus =
              'Restored saved progress (${restored.elapsedSeconds}s)';
          debugPrint(
            'Active hike restored: ${restored.elapsedSeconds}s, ${restored.distanceMeters}m',
          );
        }
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _status = 'Unable to load trails.';
        _snapshotBlocked = true;
      });

      debugPrint('Load trails error: $error');
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  String _formatTime(Duration duration) {
    final hours = duration.inHours.toString().padLeft(2, '0');

    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');

    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');

    return '$hours:$minutes:$seconds';
  }

  void _startTimer() {
    _timer?.cancel();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _isTracking && !_isPaused) {
        setState(() {});
      }
    });
  }

  void _startLocationTracking() {
    _positionSubscription = _locationService.getPositionStream().listen(
      (position) {
        if (!mounted || !_isTracking || _isPaused) {
          return;
        }

        // Ignore inaccurate GPS readings.
        if (!position.accuracy.isFinite || position.accuracy > 30) {
          setState(() {
            _status = 'Waiting for a better GPS signal...';
          });
          return;
        }

        final previous = _previousPosition;

        setState(() {
          _status = 'Recording hike...';

          if (previous != null) {
            final distance = _locationService.calculateDistance(
              previous,
              position,
            );

            if (distance.isFinite && distance >= 5) {
              _distanceMeters += distance;

              final elevationChange = position.altitude - previous.altitude;

              if (elevationChange.isFinite && elevationChange >= 3) {
                _elevationMeters += elevationChange;
              }
            } else {
              return;
            }
          }

          _previousPosition = position;
        });
      },
      onError: (Object error) {
        if (!mounted) return;

        setState(() {
          _status = 'GPS signal unavailable.';
          _previousPosition = null;
        });

        debugPrint('GPS tracking error: $error');
      },
      onDone: () {
        if (!mounted || !_isTracking || _isPaused) {
          return;
        }

        setState(() {
          _stopwatch.stop();
          _timer?.cancel();
          _isPaused = true;
          _previousPosition = null;
          _status = 'GPS disconnected. Hike paused.';
        });
        _saveTimer?.cancel();
        unawaited(_saveProgress());
      },
    );
  }

  Future<void> _startHike() async {
    if (_selectedTrailId == null || _isTracking || _busy || _snapshotBlocked) {
      return;
    }

    setState(() {
      _busy = true;
      _status = 'Connecting to GPS...';
    });

    try {
      final trail = await _database.getTrailById(_selectedTrailId!);

      if (trail == null) {
        throw StateError('Selected trail no longer exists.');
      }

      final position = await _locationService.getCurrentPosition();

      if (!mounted) return;

      setState(() {
        _distanceMeters = 0;
        _elevationMeters = 0;
        _startedAt = DateTime.now().toUtc().toIso8601String();

        _previousPosition = position.accuracy <= 30 ? position : null;

        _isTracking = true;
        _isPaused = false;

        _restoredSeconds = 0;
        _stopwatch.reset();
        _stopwatch.start();

        _status = 'Recording hike...';
      });

      _startTimer();
      _startLocationTracking();
      await _saveProgress();
      _startAutoSave();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _stopwatch.stop();
        _timer?.cancel();
        _isTracking = false;
        _isPaused = false;

        _status = error is StateError
            ? error.message
            : 'Unable to start hike. Check GPS.';
      });

      debugPrint('Start hike error: $error');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _pauseHike() async {
    if (!_isTracking || _isPaused || _busy) {
      return;
    }

    setState(() {
      _busy = true;
      _isPaused = true;
      _status = 'Hike paused';
    });

    _stopwatch.stop();
    _timer?.cancel();

    _saveTimer?.cancel();
    try {
      await _positionSubscription?.cancel();
    } catch (error) {
      debugPrint('GPS cancel error: $error');
    }
    _positionSubscription = null;
    _previousPosition = null;
    await _saveProgress();

    if (!mounted) return;

    setState(() {
      _busy = false;
    });
  }

  Future<void> _resumeHike() async {
    if (!_isTracking || !_isPaused || _busy || _completedPendingClear) {
      return;
    }

    setState(() {
      _busy = true;
      _status = 'Reconnecting to GPS...';
    });

    try {
      await _positionSubscription?.cancel();
      _positionSubscription = null;

      final position = await _locationService.getCurrentPosition();

      if (!mounted) return;

      setState(() {
        _previousPosition = position.accuracy <= 30 ? position : null;

        _isPaused = false;
        _status = 'Recording hike...';
      });

      _stopwatch.start();
      _startTimer();
      _startLocationTracking();
      await _saveProgress();
      _startAutoSave();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _stopwatch.stop();
        _timer?.cancel();
        _isPaused = true;
        _status = 'Unable to resume. Check GPS.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _ensureCompletionLedger() async {
    final db = await _database.database;
    await db.execute(
      'CREATE TABLE IF NOT EXISTS completed_hike_sessions (session_id TEXT PRIMARY KEY, hike_id INTEGER NOT NULL)',
    );
  }

  Future<bool> _alreadyCompleted(String sessionId) async {
    await _ensureCompletionLedger();
    final db = await _database.database;
    final rows = await db.query(
      'completed_hike_sessions',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<int> _insertCompletedOnce(HikeRecord hike, String sessionId) async {
    await _ensureCompletionLedger();
    final db = await _database.database;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'completed_hike_sessions',
        where: 'session_id = ?',
        whereArgs: [sessionId],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        return rows.first['hike_id'] as int;
      }
      final id = await txn.insert('hike_records', {
        'trailId': hike.trailId,
        'distance': hike.distance,
        'durationSeconds': hike.durationSeconds,
        'elevationGain': hike.elevationGain,
        'completedAt': hike.completedAt,
        'notes': hike.notes,
        'rating': hike.rating,
      });
      await txn.insert('completed_hike_sessions', {
        'session_id': sessionId,
        'hike_id': id,
      });
      return id;
    });
  }

  Future<void> _finishHike() async {
    if (!_isTracking || _selectedTrailId == null || _busy) {
      return;
    }

    if (_elapsed.inSeconds < 1) {
      _showMessage('Record at least one second before finishing.');
      return;
    }

    setState(() {
      _busy = true;
      _isPaused = true;
      _status = 'Saving hike...';
    });

    _stopwatch.stop();
    _timer?.cancel();

    try {
      await _positionSubscription?.cancel();
      _positionSubscription = null;
      _previousPosition = null;

      _saveTimer?.cancel();
      if (!_completedPendingClear) {
        await _saveProgress();
        final hike = HikeRecord(
          trailId: _selectedTrailId!,
          distance: _distanceMiles,
          durationSeconds: _elapsed.inSeconds,
          elevationGain: _elevationFeet,
          completedAt: DateTime.now().toUtc().toIso8601String(),
          notes: '',
          rating: 0,
        );

        final hikeId = await _insertCompletedOnce(hike, _startedAt!);
        _completedPendingClear = true;
        debugPrint('Saved hike ID: $hikeId');
      }
      await _clearProgress();
      _completedPendingClear = false;
      _startedAt = null;
      if (!mounted) return;
      setState(() {
        _isTracking = false;
        _isPaused = false;
        _status = 'Hike saved successfully!';
      });
      _showMessage('Hike saved successfully!');
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isPaused = true;
        _status = _completedPendingClear
            ? 'Hike saved. Retry Finish to clear snapshot.'
            : 'Unable to save. Retry Finish Hike.';
      });

      _showMessage('Unable to save hike.');

      debugPrint('Save hike error: $error');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _resetHike() async {
    if (_busy || _completedPendingClear) return;

    if (_isTracking || _snapshotBlocked) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Reset Hike?'),
            content: const Text(
              'Your current unsaved hiking activity '
              'will be discarded.',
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

      if (!mounted || confirmed != true) return;
    }

    setState(() {
      _busy = true;
      _isPaused = true;
    });

    _saveTimer?.cancel();
    _timer?.cancel();
    _stopwatch.stop();
    try {
      await _positionSubscription?.cancel();
      _positionSubscription = null;
      await _clearProgress();
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _status = 'Unable to reset. Retry Reset Hike.';
        });
      }
      return;
    }
    _stopwatch.reset();
    _restoredSeconds = 0;
    _startedAt = null;

    if (!mounted) return;

    setState(() {
      _isTracking = false;
      _isPaused = false;
      _snapshotBlocked = false;
      _distanceMeters = 0;
      _elevationMeters = 0;
      _previousPosition = null;
      _busy = false;
      _status = 'Ready to start';
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveTimer?.cancel();
    _timer?.cancel();
    _stopwatch.stop();
    _positionSubscription?.cancel();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final primary = Theme.of(context).colorScheme.primary;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.directions_walk, size: 65, color: primary),

          const SizedBox(height: 12),

          const Text(
            'Record Your Adventure',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 24),

          DropdownButtonFormField<int>(
            key: ValueKey('trail-$_selectedTrailId-${_trails.length}'),
            initialValue: _selectedTrailId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Select your trail',
              prefixIcon: Icon(Icons.landscape),
            ),
            items: _trails.map((trail) {
              return DropdownMenuItem<int>(
                value: trail.id,
                child: Text(trail.name, overflow: TextOverflow.ellipsis),
              );
            }).toList(),
            onChanged: _isTracking || _busy
                ? null
                : (value) {
                    setState(() {
                      _selectedTrailId = value;
                    });
                  },
          ),

          TextButton.icon(
            onPressed: _isTracking || _busy ? null : _loadTrails,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh Trails'),
          ),

          const SizedBox(height: 12),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    _isPaused
                        ? Icons.pause_circle
                        : _isTracking
                        ? Icons.gps_fixed
                        : Icons.info_outline,
                    color: primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _status,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          Card(
            child: ListTile(
              leading: const Icon(Icons.save),
              title: Text(_storageStatus),
            ),
          ),
          const SizedBox(height: 12),
          TrackerStatCard(
            icon: Icons.timer,
            label: 'Elapsed Time',
            value: _formatTime(_elapsed),
          ),

          Row(
            children: [
              Expanded(
                child: TrackerStatCard(
                  icon: Icons.route,
                  label: 'Distance',
                  value: '${_distanceMiles.toStringAsFixed(2)} mi',
                ),
              ),
              Expanded(
                child: TrackerStatCard(
                  icon: Icons.terrain,
                  label: 'Elevation Gain',
                  value: '${_elevationFeet.toStringAsFixed(0)} ft',
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          if (_busy)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(),
              ),
            ),

          if (!_isTracking)
            ElevatedButton.icon(
              onPressed: _busy || _snapshotBlocked || _selectedTrailId == null
                  ? null
                  : _startHike,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Start Hike'),
            ),

          if (_isTracking) ...[
            ElevatedButton.icon(
              onPressed: _busy || _completedPendingClear
                  ? null
                  : _isPaused
                  ? _resumeHike
                  : _pauseHike,
              icon: Icon(_isPaused ? Icons.play_arrow : Icons.pause),
              label: Text(_isPaused ? 'Resume Hike' : 'Pause Hike'),
            ),

            const SizedBox(height: 12),

            ElevatedButton.icon(
              onPressed: _busy ? null : _finishHike,
              icon: const Icon(Icons.flag),
              label: const Text('Finish Hike'),
            ),
          ],

          const SizedBox(height: 12),

          OutlinedButton.icon(
            onPressed: _busy || _completedPendingClear ? null : _resetHike,
            icon: const Icon(Icons.restart_alt),
            label: const Text('Reset Hike'),
          ),

          const SizedBox(height: 16),

          const Text(
            'Keep BigFoot open while recording. '
            'GPS distance and elevation are estimates.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class TrackerStatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const TrackerStatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Icon(icon, size: 30, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 10),
            Text(
              value,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
