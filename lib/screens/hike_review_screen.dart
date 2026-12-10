import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/hike_record.dart';

class HikeReviewScreen extends StatefulWidget {
  final HikeRecord hike;
  final String trailName;

  const HikeReviewScreen({
    super.key,
    required this.hike,
    required this.trailName,
  });

  @override
  State<HikeReviewScreen> createState() => _HikeReviewScreenState();
}

class _HikeReviewScreenState extends State<HikeReviewScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _notesController;

  int _rating = 0;
  bool _saving = false;

  final List<String> _ratingLabels = [
    'Select a rating',
    'Poor',
    'Fair',
    'Good',
    'Very good',
    'Excellent',
  ];

  @override
  void initState() {
    super.initState();

    _notesController = TextEditingController(text: widget.hike.notes);

    _rating = widget.hike.rating;
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveReview() async {
    if (_saving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_rating < 1 || _rating > 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a rating from 1 to 5.')),
      );

      return;
    }

    setState(() {
      _saving = true;
    });

    final updatedHike = HikeRecord(
      id: widget.hike.id,
      trailId: widget.hike.trailId,
      distance: widget.hike.distance,
      durationSeconds: widget.hike.durationSeconds,
      elevationGain: widget.hike.elevationGain,
      completedAt: widget.hike.completedAt,
      notes: _notesController.text.trim(),
      rating: _rating,
    );

    try {
      final updated = await DatabaseHelper.instance.updateHike(updatedHike);

      if (updated == 0) {
        throw StateError('Hike no longer exists.');
      }

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Unable to save review.')));

      debugPrint('Review error: $error');
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Hike Review')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.landscape,
                  size: 65,
                  color: Theme.of(context).colorScheme.primary,
                ),

                const SizedBox(height: 16),

                Text(
                  widget.trailName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                const Text(
                  'How was your adventure?',
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 20),

                Wrap(
                  alignment: WrapAlignment.center,
                  children: List.generate(5, (index) {
                    final value = index + 1;

                    return IconButton(
                      tooltip: 'Rate $value out of 5',
                      onPressed: _saving
                          ? null
                          : () {
                              setState(() {
                                _rating = value;
                              });
                            },
                      iconSize: 36,
                      icon: Icon(
                        value <= _rating ? Icons.star : Icons.star_border,
                        color: Colors.amber.shade700,
                      ),
                    );
                  }),
                ),

                Text(
                  _ratingLabels[_rating],
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 24),

                TextFormField(
                  controller: _notesController,
                  enabled: !_saving,
                  maxLines: 5,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: 'Hiking reflection',
                    hintText: 'Describe your hiking experience...',
                    alignLabelWithHint: true,
                  ),
                  validator: (value) {
                    if ((value?.length ?? 0) > 500) {
                      return 'Use 500 characters or fewer.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 20),

                ElevatedButton.icon(
                  onPressed: _saving ? null : _saveReview,
                  icon: const Icon(Icons.save),
                  label: Text(_saving ? 'Saving...' : 'Save Review'),
                ),

                const SizedBox(height: 12),

                OutlinedButton(
                  onPressed: _saving
                      ? null
                      : () {
                          Navigator.of(context).pop();
                        },
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
