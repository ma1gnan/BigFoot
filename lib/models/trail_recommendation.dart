
import 'trail.dart';

class TrailRecommendation {
  final Trail trail;
  final int score;
  final List<String> reasons;
  final List<String> warnings;

  const TrailRecommendation({
    required this.trail,
    required this.score,
    required this.reasons,
    required this.warnings,
  });
}

class ExcludedTrail {
  final Trail trail;
  final List<String> reasons;

  const ExcludedTrail({
    required this.trail,
    required this.reasons,
  });
}

class RecommendationResult {
  final List<TrailRecommendation> recommendations;
  final List<ExcludedTrail> excludedTrails;
  final Trail? baselineTrail;

  const RecommendationResult({
    required this.recommendations,
    required this.excludedTrails,
    required this.baselineTrail,
  });
}
