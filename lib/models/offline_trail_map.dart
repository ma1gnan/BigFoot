import 'dart:ui';

class MapPointOfInterest {
  final String name;
  final double x;
  final double y;

  const MapPointOfInterest({
    required this.name,
    required this.x,
    required this.y,
  });

  factory MapPointOfInterest.fromJson(Map<String, dynamic> json) {
    return MapPointOfInterest(
      name: json['name'] as String,
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
    );
  }
}

class OfflineTrailMap {
  final String id;
  final String trailName;
  final String description;
  final List<Offset> route;
  final List<MapPointOfInterest> pointsOfInterest;

  const OfflineTrailMap({
    required this.id,
    required this.trailName,
    required this.description,
    required this.route,
    required this.pointsOfInterest,
  });

  factory OfflineTrailMap.fromJson(Map<String, dynamic> json) {
    final routeData = json['route'] as List<dynamic>;

    final interestData = json['pointsOfInterest'] as List<dynamic>;

    return OfflineTrailMap(
      id: json['id'] as String,
      trailName: json['trailName'] as String,
      description: json['description'] as String,
      route: routeData.map((point) {
        final coordinates = point as List<dynamic>;

        return Offset(
          (coordinates[0] as num).toDouble(),
          (coordinates[1] as num).toDouble(),
        );
      }).toList(),
      pointsOfInterest: interestData.map((point) {
        return MapPointOfInterest.fromJson(point as Map<String, dynamic>);
      }).toList(),
    );
  }

  bool get isValid {
    return id.trim().isNotEmpty &&
        trailName.trim().isNotEmpty &&
        route.length >= 2 &&
        route.every(
          (point) =>
              point.dx.isFinite &&
              point.dy.isFinite &&
              point.dx >= 0 &&
              point.dx <= 1 &&
              point.dy >= 0 &&
              point.dy <= 1,
        ) &&
        pointsOfInterest.every(
          (point) =>
              point.name.trim().isNotEmpty &&
              point.x.isFinite &&
              point.y.isFinite &&
              point.x >= 0 &&
              point.x <= 1 &&
              point.y >= 0 &&
              point.y <= 1,
        );
  }
}
