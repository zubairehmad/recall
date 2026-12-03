import 'package:flutter/material.dart';

import '../../settings/screens/settings_screen.dart';
import '../widgets/quick_add_section.dart';
import '../widgets/basic_overview_section.dart';
import '../widgets/recently_added_section.dart';
import '../../../core/widgets/custom_sliver_app_bar.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const EdgeInsetsGeometry padding = EdgeInsets.symmetric(
      horizontal: 12,
      vertical: 10,
    );

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(
            child: SizedBox(height: 12),
          ),
          CustomSliverAppBar(
            title: 'Recall',
            subtitle: 'Your personal knowledge space.',
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: IconButton(
                  onPressed: () =>
                      Navigator.of(context).pushNamed(SettingsScreen.routeName),
                  icon: const Icon(
                    Icons.settings,
                    size: 28,
                  ),
                ),
              ),
            ],
          ),
          const SliverToBoxAdapter(
            child: SizedBox(height: 12),
          ),
          const SliverPadding(
            padding: padding,
            sliver: QuickAddSection(),
          ),
          const SliverPadding(
            padding: padding,
            sliver: BasicOverviewSection(),
          ),
          const SliverPadding(
            padding: padding,
            sliver: RecentlyAddedSection(),
          ),
        ],
      ),
    );
  }
}
