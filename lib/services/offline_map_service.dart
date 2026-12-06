import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/offline_trail_map.dart';

class OfflineMapService {
  static const String _assetPath = 'assets/maps/trail_maps.json';

  Future<List<OfflineTrailMap>> loadMaps() async {
    final content = await rootBundle.loadString(_assetPath);

    final decoded = jsonDecode(content);

    if (decoded is! List) {
      throw const FormatException('Invalid offline map dataset.');
    }

    final maps = decoded.map((item) {
      final map = OfflineTrailMap.fromJson(item as Map<String, dynamic>);

      if (!map.isValid) {
        throw const FormatException('Invalid offline trail map.');
      }

      return map;
    }).toList();

    return maps;
  }

  Future<OfflineTrailMap?> getMapForTrail(String trailName) async {
    final maps = await loadMaps();

    final normalizedName = trailName.trim().toLowerCase();

    for (final map in maps) {
      if (map.trailName.trim().toLowerCase() == normalizedName) {
        return map;
      }
    }

    return null;
  }
}
