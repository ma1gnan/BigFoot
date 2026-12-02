class HikeRecord {
  final int? id;
  final int trailId;
  final double distance;
  final int durationSeconds;
  final double elevationGain;
  final String completedAt;
  final String notes;
  final int rating;

  const HikeRecord({
    this.id,
    required this.trailId,
    required this.distance,
    required this.durationSeconds,
    required this.elevationGain,
    required this.completedAt,
    this.notes = '',
    this.rating = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'trailId': trailId,
      'distance': distance,
      'durationSeconds': durationSeconds,
      'elevationGain': elevationGain,
      'completedAt': completedAt,
      'notes': notes,
      'rating': rating,
    };
  }

  factory HikeRecord.fromMap(Map<String, dynamic> map) {
    return HikeRecord(
      id: map['id'] as int?,
      trailId: map['trailId'] as int,
      distance: (map['distance'] as num).toDouble(),
      durationSeconds: map['durationSeconds'] as int,
      elevationGain: (map['elevationGain'] as num).toDouble(),
      completedAt: map['completedAt'] as String,
      notes: map['notes'] as String,
      rating: map['rating'] as int,
    );
  }
}
