import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted place model for Saved Places (Home, Work, Saved) and Recent Searches.
class SavedPlace {
  final String name;
  final String address;
  final double lat;
  final double lng;

  const SavedPlace({
    required this.name,
    required this.address,
    required this.lat,
    required this.lng,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'address': address,
        'lat': lat,
        'lng': lng,
      };

  factory SavedPlace.fromJson(Map<String, dynamic> json) {
    return SavedPlace(
      name: json['name'] as String? ?? '',
      address: json['address'] as String? ?? '',
      lat: (json['lat'] as num?)?.toDouble() ?? 0.0,
      lng: (json['lng'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Local storage for saved places & recent destination searches.
class PlacesStorage {
  static const String _recentKey = 'recent_places_v2';
  static const String _legacyRecentKey = 'recent_searches';

  static String _savedKey(String slot) => 'saved_place_$slot';

  static Future<SavedPlace?> getSavedPlace(String slot) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_savedKey(slot));
    if (raw == null || raw.isEmpty) return null;
    try {
      return SavedPlace.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> setSavedPlace(String slot, SavedPlace place) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_savedKey(slot), jsonEncode(place.toJson()));
  }

  static Future<void> clearSavedPlace(String slot) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_savedKey(slot));
  }

  /// Clear all saved and recent places (called on logout).
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_recentKey);
    await prefs.remove(_legacyRecentKey);
    await prefs.remove(_savedKey('home'));
    await prefs.remove(_savedKey('work'));
    await prefs.remove(_savedKey('saved'));
  }

  static Future<List<SavedPlace>> getRecentPlaces() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_recentKey);
    if (rawList != null && rawList.isNotEmpty) {
      final result = <SavedPlace>[];
      for (final item in rawList) {
        try {
          result.add(
              SavedPlace.fromJson(jsonDecode(item) as Map<String, dynamic>));
        } catch (_) {}
      }
      return result;
    }

    // Migrate legacy string-only searches if present
    final legacy = prefs.getStringList(_legacyRecentKey) ?? [];
    return legacy
        .map(
            (name) => SavedPlace(name: name, address: name, lat: 0.0, lng: 0.0))
        .toList();
  }

  static Future<void> addRecentPlace(SavedPlace place) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await getRecentPlaces();
    existing
        .removeWhere((p) => p.name.toLowerCase() == place.name.toLowerCase());
    existing.insert(0, place);
    final trimmed = existing.take(8).toList();
    await prefs.setStringList(
      _recentKey,
      trimmed.map((p) => jsonEncode(p.toJson())).toList(),
    );
    await prefs.setStringList(
      _legacyRecentKey,
      trimmed.map((p) => p.name).toList(),
    );
  }
}
