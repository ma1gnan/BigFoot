import 'package:flutter/material.dart';

import '../services/achievement_service.dart';

class AchievementCard extends StatelessWidget {
  final Achievement achievement;

  const AchievementCard({super.key, required this.achievement});

  @override
  Widget build(BuildContext context) {
    final color = achievement.unlocked ? Colors.amber.shade700 : Colors.grey;

    return SizedBox(
      width: 150,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: color.withValues(alpha: 0.15),
                child: Icon(achievement.icon, color: color, size: 30),
              ),

              const SizedBox(height: 10),

              Text(
                achievement.title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 6),

              Text(
                achievement.description,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12),
              ),

              const SizedBox(height: 8),

              Icon(
                achievement.unlocked ? Icons.check_circle : Icons.lock_outline,
                color: achievement.unlocked ? Colors.green : Colors.grey,
                size: 20,
              ),

              Text(
                achievement.unlocked ? 'Unlocked' : 'Locked',
                style: TextStyle(
                  fontSize: 12,
                  color: achievement.unlocked ? Colors.green : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
