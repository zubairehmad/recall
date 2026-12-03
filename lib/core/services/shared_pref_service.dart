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

  static DateTime? getLastBackupRestored() {
    final millisecondsSinceEpoch = _sharedPref.getInt('lastBackupRestored');

    return millisecondsSinceEpoch == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(millisecondsSinceEpoch);
  }
}
