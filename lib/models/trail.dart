class Trail {
  final int? id;
  final String name;
  final double distance;
  final String difficulty;
  final String terrain;
  final int estimatedMinutes;
  final String condition;
  final String notes;
  final String updatedAt;

  const Trail({
    this.id,
    required this.name,
    required this.distance,
    required this.difficulty,
    required this.terrain,
    required this.estimatedMinutes,
    required this.condition,
    this.notes = '',
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'distance': distance,
      'difficulty': difficulty,
      'terrain': terrain,
      'estimatedMinutes': estimatedMinutes,
      'condition': condition,
      'notes': notes,
      'updatedAt': updatedAt,
    };
  }

  factory Trail.fromMap(Map<String, dynamic> map) {
    return Trail(
      id: map['id'] as int?,
      name: map['name'] as String,
      distance: (map['distance'] as num).toDouble(),
      difficulty: map['difficulty'] as String,
      terrain: map['terrain'] as String,
      estimatedMinutes: map['estimatedMinutes'] as int,
      condition: map['condition'] as String,
      notes: map['notes'] as String,
      updatedAt: map['updatedAt'] as String,
    );
  }
}
