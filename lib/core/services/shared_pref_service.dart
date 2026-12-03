import 'package:flutter/material.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

class SharedPrefService {
  const SharedPrefService._();

  static late final SharedPreferencesWithCache _sharedPref;

  static Future<void> initialize() async {
    _sharedPref = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );
  }

  static Future<void> setLastBackupRestored(DateTime lastBackupRestored) async {
    await _sharedPref.setInt(
      'lastBackupRestored',
      lastBackupRestored.millisecondsSinceEpoch,
    );
  }

  static Future<void> setThemeMode(ThemeMode mode) async {
    await _sharedPref.setString('themeMode', mode.name);
  }

  static DateTime? getLastBackupRestored() {
    final millisecondsSinceEpoch = _sharedPref.getInt('lastBackupRestored');

    return millisecondsSinceEpoch == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(millisecondsSinceEpoch);
  }

  static ThemeMode? getThemeMode() {
    final name = _sharedPref.getString('themeMode');
    return name == null ? null : ThemeMode.values.byName(name);
  }
}
