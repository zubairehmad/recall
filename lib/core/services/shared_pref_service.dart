import 'package:flutter/material.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

class SharedPrefService {
  const SharedPrefService._();

  static const _keys = (
    themeMode: 'themeMode',
    lastRestored: 'lastBackupRestored',
  );

  static late final SharedPreferencesWithCache _sharedPref;

  static Future<void> initialize() async {
    _sharedPref = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );
  }

  static Future<void> setLastBackupRestored({
    required String accId,
    required DateTime lastBackupRestored,
    bool clearOthers = false,
  }) async {
    if (clearOthers) {
      final themeMode = _sharedPref.getString(_keys.themeMode);
      await _sharedPref.clear();

      if (themeMode != null) {
        await _sharedPref.setString(_keys.themeMode, themeMode);
      }
    }

    await _sharedPref.setInt(
      '${_keys.lastRestored}_$accId',
      lastBackupRestored.millisecondsSinceEpoch,
    );
  }

  static Future<void> setThemeMode(ThemeMode mode) async {
    await _sharedPref.setString(_keys.themeMode, mode.name);
  }

  static DateTime? getLastBackupRestored(String accId) {
    final millisecondsSinceEpoch = _sharedPref.getInt(
      '${_keys.lastRestored}_$accId',
    );

    return millisecondsSinceEpoch == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(millisecondsSinceEpoch);
  }

  static ThemeMode? getThemeMode() {
    final name = _sharedPref.getString(_keys.themeMode);
    return name == null ? null : ThemeMode.values.byName(name);
  }
}
