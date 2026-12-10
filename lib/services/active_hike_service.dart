import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/active_hike.dart';

class ActiveHikeService {
  static const String _activeHikeKey = 'bigfoot_active_hike';

  Future<void> saveActiveHike(ActiveHike hike) async {
    if (!hike.isValid) {
      throw ArgumentError('Cannot save invalid hike data.');
    }

    final prefs = await SharedPreferences.getInstance();

    final encoded = jsonEncode(hike.toJson());

    final saved = await prefs.setString(_activeHikeKey, encoded);

    if (!saved) {
      throw StateError('Unable to save active hike.');
    }
  }

  Future<ActiveHike?> loadActiveHike() async {
    final prefs = await SharedPreferences.getInstance();

    final storedData = prefs.getString(_activeHikeKey);

    if (storedData == null) {
      return null;
    }

    try {
      final decoded = jsonDecode(storedData);

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid active hike format.');
      }

      return ActiveHike.fromJson(decoded);
    } catch (_) {
      throw const FormatException('Saved active hike data is invalid.');
    }
  }

  Future<bool> hasActiveHike() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.containsKey(_activeHikeKey);
  }

  Future<void> clearActiveHike() async {
    final prefs = await SharedPreferences.getInstance();

    final removed = await prefs.remove(_activeHikeKey);

    if (!removed) {
      throw StateError('Unable to clear active hike.');
    }
  }
}
