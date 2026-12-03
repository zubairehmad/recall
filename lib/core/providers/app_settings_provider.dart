import 'package:flutter/material.dart';

import '../services/shared_pref_service.dart';

class AppSettingsProvider with ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;

  AppSettingsProvider() {
    _themeMode = SharedPrefService.getThemeMode() ?? ThemeMode.system;
  }

  ThemeMode get themeMode => _themeMode;

  Future<void> setThemeMode(ThemeMode themeMode) async {
    if (_themeMode != themeMode) {
      _themeMode = themeMode;
      notifyListeners();
      await SharedPrefService.setThemeMode(themeMode);
    }
  }
}
