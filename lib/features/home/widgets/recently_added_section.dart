import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../information/models/information.dart';
import '../../information/widgets/information_list_item.dart';
import '../../information/providers/information_provider.dart';
import '../../navigation/providers/main_navigation_provider.dart';

class RecentlyAddedSection extends StatelessWidget {
  const RecentlyAddedSection({super.key});

  @override
  Widget build(BuildContext context) {
    final recentlyAdded = context
        .select<InformationProvider, List<Information>>(
          (p) => p.recentlyAddedList,
        );
    final navProvider = context.read<MainNavigationProvider>();
    final infoProvider = context.read<InformationProvider>();

    if (recentlyAdded.isEmpty) {
      return const SliverToBoxAdapter(
        child: SizedBox.shrink(),
      );
    }

    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recently added',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  infoProvider.updateFilter(
                    const InformationFilter(
                      sortOrder: InformationSortOrder.newestFirst,
                    ),
                  );
                  navProvider.navigateTo(MainTab.library);
                },
                label: const Text('See all'),
                icon: const Icon(Icons.arrow_forward),
                iconAlignment: IconAlignment.end,
              ),
            ],
          ),
        ),
        const SliverToBoxAdapter(
          child: SizedBox(height: 8),
        ),
        SliverList.separated(
          itemBuilder: (_, i) => InformationListItem(
            information: recentlyAdded[i],
          ),
          separatorBuilder: (_, _) => Padding(
            padding: const EdgeInsetsGeometry.symmetric(
              horizontal: 18,
              vertical: 2,
            ),
            child: Divider(
              radius: const BorderRadius.all(Radius.circular(28)),
              color: Theme.of(context).colorScheme.onSurface.withAlpha(100),
            ),
          ),
          itemCount: recentlyAdded.length,
        ),
      ],
    );
  }
}
