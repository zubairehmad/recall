import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../home/screens/home_screen.dart';
import '../../information/screens/information_list_screen.dart';
import '../../statistics/screens/statistics_screen.dart';
import '../../backup/screens/backup_screen.dart';
import '../providers/main_navigation_provider.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  static const _screens = [
    HomeScreen(),
    InformationListScreen(),
    StatisticsScreen(),
    BackupScreen(),
  ];

  final _controller = PageController();
  late MainNavigationProvider _navigation;

  @override
  void initState() {
    super.initState();
    _navigation = context.read<MainNavigationProvider>();
    _navigation.addListener(_onNavigationChanged);
  }

  @override
  void dispose() {
    _navigation.removeListener(_onNavigationChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedIdx = context.select<MainNavigationProvider, int>(
      (p) => p.selectedTab.index,
    );

    return PopScope(
      canPop: selectedIdx == MainTab.home.index,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          context.read<MainNavigationProvider>().navigateTo(MainTab.home);
        }
      },
      child: Scaffold(
        body: PageView(
          controller: _controller,
          onPageChanged: _onDestinationSelected,
          children: _screens,
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: selectedIdx,
          onDestinationSelected: _onDestinationSelected,
          labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
          overlayColor: WidgetStateColor.transparent,
          indicatorColor: Colors.transparent,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(
                Icons.home_outlined,
                size: 30,
              ),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.library_books_outlined),
              selectedIcon: Icon(
                Icons.library_books_outlined,
                size: 30,
              ),
              label: 'Library',
            ),
            NavigationDestination(
              icon: Icon(Icons.leaderboard_outlined),
              selectedIcon: Icon(
                Icons.leaderboard_outlined,
                size: 30,
              ),
              label: 'Statistics',
            ),
            NavigationDestination(
              icon: Icon(Icons.backup_outlined),
              selectedIcon: Icon(
                Icons.backup_outlined,
                size: 30,
              ),
              label: 'Backup',
            ),
          ],
        ),
      ),
    );
  }

  void _onNavigationChanged() {
    final index = _navigation.selectedTab.index;
    if (!_controller.hasClients) return;

    final currentPage = _controller.page;
    if (currentPage == null || currentPage.round() == index) return;

    if ((currentPage.round() - index).abs() == 1) {
      _controller.animateToPage(
        index,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
    } else {
      _controller.jumpToPage(index);
    }
  }

  void _onDestinationSelected(int index) {
    _navigation.navigateTo(MainTab.values[index]);
  }
}
