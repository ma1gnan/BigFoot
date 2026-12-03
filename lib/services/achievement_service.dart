import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/hike_record.dart';

class Achievement {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final bool unlocked;

  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.unlocked,
  });
}

class AchievementService {
  static const String _storageKey = 'unlocked_achievements';

  Future<List<Achievement>> evaluate(List<HikeRecord> hikes) async {
    final preferences = await SharedPreferences.getInstance();

    final unlockedIds = (preferences.getStringList(_storageKey) ?? <String>[])
        .toSet();

    final totalDistance = hikes.fold<double>(
      0,
      (total, hike) => total + hike.distance,
    );

    final totalElevation = hikes.fold<double>(
      0,
      (total, hike) => total + hike.elevationGain,
    );

    final uniqueTrails = hikes.map((hike) => hike.trailId).toSet().length;

    if (hikes.isNotEmpty) {
      unlockedIds.add('first_adventure');
    }

    if (totalDistance >= 5) {
      unlockedIds.add('mile_explorer');
    }

    if (totalElevation >= 1000) {
      unlockedIds.add('mountain_climber');
    }

    if (uniqueTrails >= 3) {
      unlockedIds.add('trail_explorer');
    }

    if (hikes.length >= 10) {
      unlockedIds.add('bigfoot_legend');
    }

    await preferences.setStringList(_storageKey, unlockedIds.toList());

    return [
      Achievement(
        id: 'first_adventure',
        title: 'First Adventure',
        description: 'Complete your first hike.',
        icon: Icons.directions_walk,
        unlocked: unlockedIds.contains('first_adventure'),
      ),
      Achievement(
        id: 'mile_explorer',
        title: 'Mile Explorer',
        description: 'Record 5 total miles.',
        icon: Icons.route,
        unlocked: unlockedIds.contains('mile_explorer'),
      ),
      Achievement(
        id: 'mountain_climber',
        title: 'Mountain Climber',
        description: 'Gain 1,000 total feet.',
        icon: Icons.terrain,
        unlocked: unlockedIds.contains('mountain_climber'),
      ),
      Achievement(
        id: 'trail_explorer',
        title: 'Trail Explorer',
        description: 'Hike 3 different trails.',
        icon: Icons.explore,
        unlocked: unlockedIds.contains('trail_explorer'),
      ),
      Achievement(
        id: 'bigfoot_legend',
        title: 'BigFoot Legend',
        description: 'Complete 10 hikes.',
        icon: Icons.emoji_events,
        unlocked: unlockedIds.contains('bigfoot_legend'),
      ),
    ];
  }
}
