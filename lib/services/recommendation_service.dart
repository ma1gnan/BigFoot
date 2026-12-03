
import '../models/trail.dart';
import '../models/trail_recommendation.dart';
import '../models/user_preferences.dart';

class RecommendationService {
  static const Map<String, int> _difficultyRanks = {
    'Easy': 1,
    'Moderate': 2,
    'Hard': 3,
  };

  static const Map<String, int> _experienceRanks = {
    'Beginner': 1,
    'Intermediate': 2,
    'Advanced': 3,
  };

  RecommendationResult recommend(
    List<Trail> trails,
    UserPreferences preferences,
  ) {
    final experienceRank =
        _experienceRanks[preferences.experienceLevel];

    if (experienceRank == null) {
      throw ArgumentError('Invalid experience level.');
    }

    if (preferences.availableMinutes < 30 ||
        preferences.availableMinutes > 360) {
      throw ArgumentError(
        'Available time must be between '
        '30 and 360 minutes.',
      );
    }

    if (preferences.preferredDifficulty != 'Any' &&
        !_difficultyRanks.containsKey(
          preferences.preferredDifficulty,
        )) {
      throw ArgumentError(
        'Invalid preferred difficulty.',
      );
    }

    final recommendations = <TrailRecommendation>[];
    final excludedTrails = <ExcludedTrail>[];

    for (final trail in trails) {
      final exclusions = <String>[];
      final reasons = <String>[];
      final warnings = <String>[];

      final difficultyRank =
          _difficultyRanks[trail.difficulty];

      // Validate stored trail information.
      if (difficultyRank == null ||
          !trail.distance.isFinite ||
          trail.distance <= 0 ||
          trail.estimatedMinutes <= 0) {
        excludedTrails.add(
          ExcludedTrail(
            trail: trail,
            reasons: [
              'Invalid trail information.',
            ],
          ),
        );

        continue;
      }

      if (![
        'Dry',
        'Wet',
        'Hazardous',
        'Unknown',
      ].contains(trail.condition)) {
        exclusions.add(
          'Invalid trail condition.',
        );
      }

      // Apply eligibility rules before scoring.
      if (trail.condition == 'Hazardous') {
        exclusions.add(
          'Hazardous trail conditions.',
        );
      }

      if (difficultyRank > experienceRank) {
        exclusions.add(
          'Difficulty exceeds your '
          'selected experience level.',
        );
      }

      if (trail.estimatedMinutes >
          preferences.availableMinutes) {
        exclusions.add(
          'Requires more time than you '
          'have available.',
        );
      }

      if (preferences.avoidWetTrails &&
          trail.condition == 'Wet') {
        exclusions.add(
          'Conflicts with your wet-trail preference.',
        );
      }

      if (exclusions.isNotEmpty) {
        excludedTrails.add(
          ExcludedTrail(
            trail: trail,
            reasons: exclusions,
          ),
        );

        continue;
      }

      int score = 0;

      // Experience compatibility: 35 points.
      if (difficultyRank == experienceRank) {
        score += 35;

        reasons.add(
          'Matches your hiking experience.',
        );
      } else {
        score += 25;

        reasons.add(
          'Within your hiking experience level.',
        );
      }

      // Preferred difficulty: 25 points.
      if (preferences.preferredDifficulty == 'Any' ||
          preferences.preferredDifficulty ==
              trail.difficulty) {
        score += 25;

        reasons.add(
          'Matches your preferred difficulty.',
        );
      } else {
        score += 10;

        reasons.add(
          'Suitable, but differs from your '
          'preferred difficulty.',
        );
      }

      // Available time: 25 points.
      score += 25;

      reasons.add(
        'Fits your available hiking time '
        '(${trail.estimatedMinutes} minutes).',
      );

      // Trail conditions: 15 points.
      switch (trail.condition) {
        case 'Dry':
          score += 15;

          reasons.add(
            'Recorded trail conditions are dry.',
          );

          break;

        case 'Wet':
          score += 8;

          warnings.add(
            'Wet conditions may increase '
            'slipping risks.',
          );

          break;

        case 'Unknown':
          score += 5;

          warnings.add(
            'Trail conditions are unknown. '
            'Verify conditions before hiking.',
          );

          break;
      }

      recommendations.add(
        TrailRecommendation(
          trail: trail,
          score: score,
          reasons: reasons,
          warnings: warnings,
        ),
      );
    }

    // Highest suitability score first.
    // Shorter distance breaks equal-score ties.
    recommendations.sort((a, b) {
      final scoreComparison =
          b.score.compareTo(a.score);

      if (scoreComparison != 0) {
        return scoreComparison;
      }

      final distanceComparison =
          a.trail.distance.compareTo(
        b.trail.distance,
      );

      if (distanceComparison != 0) {
        return distanceComparison;
      }

      return a.trail.name.compareTo(
        b.trail.name,
      );
    });

    // Baseline: shortest valid recorded distance.
    // Intentionally ignores other preferences.
    final baselineTrails = trails.where((trail) {
      return trail.distance.isFinite &&
          trail.distance > 0;
    }).toList();

    baselineTrails.sort((a, b) {
      final distanceComparison =
          a.distance.compareTo(b.distance);

      if (distanceComparison != 0) {
        return distanceComparison;
      }

      return a.name.compareTo(b.name);
    });

    return RecommendationResult(
      recommendations: recommendations,
      excludedTrails: excludedTrails,
      baselineTrail: baselineTrails.isEmpty
          ? null
          : baselineTrails.first,
    );
  }
}
