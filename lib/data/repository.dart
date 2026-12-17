import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

class AppRepository {
  AppRepository({SharedPreferences? preferences}) : _preferences = preferences;

  static const storageKey = 'moneytrack.v1';

  SharedPreferences? _preferences;

  Future<SharedPreferences> _prefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  Future<AppData?> load() async {
    final prefs = await _prefs();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('Saved MoneyTrack data is not a record.');
    }
    return AppData.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<void> save(AppData data) async {
    final prefs = await _prefs();
    final saved = await prefs.setString(storageKey, jsonEncode(data.toJson()));
    if (!saved) {
      throw StateError('MoneyTrack could not save your data on this phone.');
    }
  }

  Future<void> clear() async {
    final prefs = await _prefs();
    await prefs.remove(storageKey);
  }
}
