import 'package:flutter/material.dart';

enum MainTab {
  home,
  library,
  statistics,
  backup,
}

class MainNavigationProvider extends ChangeNotifier {
  MainTab _selectedTab = MainTab.home;

  MainTab get selectedTab => _selectedTab;

  void navigateTo(MainTab tab) {
    if (_selectedTab == tab) return;

    _selectedTab = tab;
    notifyListeners();
  }
}
