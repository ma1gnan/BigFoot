import 'package:flutter/material.dart';

import '../services/achievement_service.dart';

class AchievementCard extends StatelessWidget {
  final Achievement achievement;

  const AchievementCard({super.key, required this.achievement});

  @override
  Widget build(BuildContext context) {
    final color = achievement.unlocked ? Colors.amber.shade800 : Colors.grey;

    return SizedBox(
      width: 180,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: color.withValues(alpha: 0.15),
                        child: Icon(achievement.icon, color: color, size: 26),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        achievement.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        achievement.description,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12),
                      ),

                      const SizedBox(height: 8),

                      Icon(
                        achievement.unlocked
                            ? Icons.check_circle
                            : Icons.lock_outline,
                        color: color,
                        size: 18,
                      ),

                      const SizedBox(height: 4),

                      Text(
                        achievement.unlocked ? 'Unlocked' : 'Locked',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
