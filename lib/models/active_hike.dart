class ActiveHike {
  final int trailId;
  final int elapsedSeconds;
  final double distanceMeters;
  final double elevationMeters;
  final String startedAt;
  final String updatedAt;

  const ActiveHike({
    required this.trailId,
    required this.elapsedSeconds,
    required this.distanceMeters,
    required this.elevationMeters,
    required this.startedAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'trailId': trailId,
      'elapsedSeconds': elapsedSeconds,
      'distanceMeters': distanceMeters,
      'elevationMeters': elevationMeters,
      'startedAt': startedAt,
      'updatedAt': updatedAt,
    };
  }

  factory ActiveHike.fromJson(Map<String, dynamic> json) {
    final hike = ActiveHike(
      trailId: json['trailId'] as int,

      elapsedSeconds: json['elapsedSeconds'] as int,

      distanceMeters: (json['distanceMeters'] as num).toDouble(),

      elevationMeters: (json['elevationMeters'] as num).toDouble(),

      startedAt: json['startedAt'] as String,

      updatedAt: json['updatedAt'] as String,
    );

    if (!hike.isValid) {
      throw const FormatException('Invalid active hike data.');
    }

    return hike;
  }

  bool get isValid {
    final start = DateTime.tryParse(startedAt);
    final update = DateTime.tryParse(updatedAt);

    return trailId > 0 &&
        elapsedSeconds >= 0 &&
        distanceMeters.isFinite &&
        distanceMeters >= 0 &&
        elevationMeters.isFinite &&
        elevationMeters >= 0 &&
        start != null &&
        update != null &&
        !update.isBefore(start);
  }
}
