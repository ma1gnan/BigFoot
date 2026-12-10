import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/trail.dart';

class TrailFormScreen extends StatefulWidget {
  final Trail? trail;
  final VoidCallback? onSaved;

  const TrailFormScreen({super.key, this.trail, this.onSaved});

  @override
  State<TrailFormScreen> createState() => _TrailFormScreenState();
}

class _TrailFormScreenState extends State<TrailFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _minutesController = TextEditingController();
  final _notesController = TextEditingController();

  double _distance = 1.0;
  String _difficulty = 'Easy';
  String _terrain = 'Forest';
  String _condition = 'Unknown';

  bool _saving = false;

  final _difficulties = ['Easy', 'Moderate', 'Hard'];

  final _terrains = [
    'Forest',
    'Mountain',
    'Rocky',
    'Lakeside',
    'Grassland',
    'Mixed',
  ];

  final _conditions = ['Dry', 'Wet', 'Hazardous', 'Unknown'];

  bool get _isEditing => widget.trail != null;

  @override
  void initState() {
    super.initState();

    final trail = widget.trail;

    if (trail != null) {
      _nameController.text = trail.name;
      _minutesController.text = trail.estimatedMinutes.toString();
      _notesController.text = trail.notes;

      _distance = trail.distance;
      _difficulty = trail.difficulty;
      _terrain = trail.terrain;
      _condition = trail.condition;
    } else {
      _minutesController.text = '30';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _minutesController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _resetForm() {
    _formKey.currentState?.reset();

    _nameController.clear();
    _minutesController.text = '30';
    _notesController.clear();

    setState(() {
      _distance = 1.0;
      _difficulty = 'Easy';
      _terrain = 'Forest';
      _condition = 'Unknown';
    });
  }

  Future<void> _saveTrail() async {
    if (_saving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _saving = true;
    });

    final trail = Trail(
      id: widget.trail?.id,
      name: _nameController.text.trim(),
      distance: _distance,
      difficulty: _difficulty,
      terrain: _terrain,
      estimatedMinutes: int.parse(_minutesController.text.trim()),
      condition: _condition,
      notes: _notesController.text.trim(),
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );

    try {
      if (_isEditing) {
        final updated = await DatabaseHelper.instance.updateTrail(trail);

        if (updated == 0) {
          throw StateError('Trail no longer exists.');
        }
      } else {
        await DatabaseHelper.instance.insertTrail(trail);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Trail updated successfully!'
                : 'Trail saved successfully!',
          ),
        ),
      );

      if (widget.onSaved != null) {
        _resetForm();
        widget.onSaved!();
      } else if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      } else {
        _resetForm();
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to save trail. Please try again.'),
        ),
      );

      debugPrint('Save trail error: $error');
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  void _changeDistance(double change) {
    setState(() {
      _distance = double.parse(
        (_distance + change).clamp(0.1, 100.0).toStringAsFixed(1),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              Icons.landscape,
              size: 60,
              color: Theme.of(context).colorScheme.primary,
            ),

            const SizedBox(height: 12),

            Text(
              _isEditing ? 'Edit Trail' : 'Add New Trail',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 24),

            TextFormField(
              controller: _nameController,
              enabled: !_saving,
              decoration: const InputDecoration(
                labelText: 'Trail name',
                prefixIcon: Icon(Icons.landscape),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Enter a trail name.';
                }
                return null;
              },
            ),

            const SizedBox(height: 20),

            Text(
              'Distance: ${_distance.toStringAsFixed(1)} miles',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Decrease distance',
                  onPressed: _saving || _distance <= 0.1
                      ? null
                      : () => _changeDistance(-0.1),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Expanded(
                  child: Slider(
                    value: _distance.clamp(0.1, 100.0).toDouble(),
                    min: 0.1,
                    max: 100,
                    divisions: 999,
                    label: '${_distance.toStringAsFixed(1)} mi',
                    onChanged: _saving
                        ? null
                        : (value) {
                            setState(() {
                              _distance = double.parse(
                                value.toStringAsFixed(1),
                              );
                            });
                          },
                  ),
                ),
                IconButton(
                  tooltip: 'Increase distance',
                  onPressed: _saving || _distance >= 100
                      ? null
                      : () => _changeDistance(0.1),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              initialValue: _difficulty,
              decoration: const InputDecoration(labelText: 'Difficulty'),
              items: _difficulties.map((value) {
                return DropdownMenuItem(value: value, child: Text(value));
              }).toList(),
              onChanged: _saving
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() {
                          _difficulty = value;
                        });
                      }
                    },
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              initialValue: _terrain,
              decoration: const InputDecoration(labelText: 'Terrain'),
              items: _terrains.map((value) {
                return DropdownMenuItem(value: value, child: Text(value));
              }).toList(),
              onChanged: _saving
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() {
                          _terrain = value;
                        });
                      }
                    },
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _minutesController,
              enabled: !_saving,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Estimated time (minutes)',
                prefixIcon: Icon(Icons.timer),
              ),
              validator: (value) {
                final minutes = int.tryParse(value?.trim() ?? '');

                if (minutes == null || minutes <= 0) {
                  return 'Enter a positive whole number.';
                }

                return null;
              },
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              initialValue: _condition,
              decoration: const InputDecoration(labelText: 'Trail condition'),
              items: _conditions.map((value) {
                return DropdownMenuItem(value: value, child: Text(value));
              }).toList(),
              onChanged: _saving
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() {
                          _condition = value;
                        });
                      }
                    },
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _notesController,
              enabled: !_saving,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Trail notes',
                alignLabelWithHint: true,
              ),
            ),

            const SizedBox(height: 24),

            ElevatedButton.icon(
              onPressed: _saving ? null : _saveTrail,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(
                _saving
                    ? 'Saving...'
                    : _isEditing
                    ? 'Update Trail'
                    : 'Save Trail',
              ),
            ),

            const SizedBox(height: 8),

            OutlinedButton(
              onPressed: _saving
                  ? null
                  : () {
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      } else {
                        _resetForm();
                      }
                    },
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}
