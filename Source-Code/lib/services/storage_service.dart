import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Thin, error-resilient wrapper around [SharedPreferences] for JSON persistence.
class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  String? _lastError;
  String? get lastError => _lastError;

  String? getString(String key) {
    try {
      return _prefs.getString(key);
    } catch (error) {
      _lastError = 'Failed to read "$key": $error';
      return null;
    }
  }

  Future<bool> setString(String key, String value) async {
    try {
      _lastError = null;
      return await _prefs.setString(key, value);
    } catch (error) {
      _lastError = 'Failed to save "$key": $error';
      return false;
    }
  }

  Future<bool> remove(String key) async {
    try {
      _lastError = null;
      return await _prefs.remove(key);
    } catch (error) {
      _lastError = 'Failed to remove "$key": $error';
      return false;
    }
  }

  /// Safely decodes a stored JSON array, returning an empty list if corrupted.
  List<Map<String, dynamic>> getJsonList(String key) {
    final raw = getString(key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) {
        _lastError = 'Invalid list format stored for "$key".';
        return [];
      }
      return decoded.whereType<Map<String, dynamic>>().toList();
    } catch (error) {
      _lastError = 'Corrupted JSON data for "$key": $error';
      return [];
    }
  }

  Future<bool> setJsonList(String key, List<Map<String, dynamic>> list) {
    return setString(key, jsonEncode(list));
  }
}
