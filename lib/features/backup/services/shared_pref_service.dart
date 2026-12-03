import 'package:shared_preferences/shared_preferences.dart';

class SharedPrefService {
  const SharedPrefService._();

  static late final SharedPreferencesWithCache _sharedPref;

  static Future<void> initialize() async {
    _sharedPref = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );
  }

  Future<void> storeLastBackupRestored(DateTime lastBackupRestored) async {
    await _sharedPref.setInt(
      'lastBackupRestored',
      lastBackupRestored.millisecondsSinceEpoch,
    );
  }

  DateTime? getLastBackupStored() {
    final millisecondsSinceEpoch = _sharedPref.getInt('lastBackupRestored');

    return millisecondsSinceEpoch == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(millisecondsSinceEpoch);
  }
}
