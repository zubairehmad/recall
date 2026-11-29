import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../information/models/information.dart';
import '../../information/providers/information_provider.dart';
import '../../navigation/providers/main_navigation_provider.dart';
import '../../statistics/providers/information_stats_provider.dart';

class BasicOverviewSection extends StatelessWidget {
  const BasicOverviewSection({super.key});

  @override
  Widget build(BuildContext context) {
    final navProvider = context.read<MainNavigationProvider>();
    final infoProvider = context.read<InformationProvider>();

    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Collection overview',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              TextButton.icon(
                onPressed: () => navProvider.navigateTo(MainTab.statistics),
                label: const Text('See more'),
                icon: const Icon(Icons.arrow_forward),
                iconAlignment: IconAlignment.end,
              ),
            ],
          ),
        ),
        const SliverToBoxAdapter(
          child: SizedBox(height: 8),
        ),
        SliverToBoxAdapter(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = (constraints.maxWidth - 6) / 2;
              final cnts = context
                  .select<InformationStatsProvider, (int, int, int, int)>(
                    (p) => (
                      p.totalSaved,
                      p.reviewedClaimsCnt,
                      p.tipsCnt,
                      p.notesCnt,
                    ),
                  );

              return Wrap(
                spacing: 6,
                runSpacing: 8,
                children: [
                  SizedBox(
                    width: width,
                    child: _CustomGridItem(
                      icon: const Icon(Icons.library_books),
                      number: cnts.$1,
                      text: 'Total saved',
                      onPressed: () {
                        infoProvider.updateFilter(const InformationFilter());
                        navProvider.navigateTo(MainTab.library);
                      },
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _CustomGridItem(
                      icon: const Icon(Icons.verified_outlined),
                      number: cnts.$2,
                      text: 'Reviewed claims',
                      onPressed: () {
                        infoProvider.updateFilter(
                          const InformationFilter(
                            types: {InformationType.claim},
                            claimStatuses: {
                              ClaimStatus.disputed,
                              ClaimStatus.incorrect,
                              ClaimStatus.verified,
                            },
                          ),
                        );
                        navProvider.navigateTo(MainTab.library);
                      },
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _CustomGridItem(
                      icon: const Icon(Icons.lightbulb_outline),
                      number: cnts.$3,
                      text: 'Tips',
                      onPressed: () {
                        infoProvider.updateFilter(
                          const InformationFilter(types: {InformationType.tip}),
                        );
                        navProvider.navigateTo(MainTab.library);
                      },
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _CustomGridItem(
                      icon: const Icon(Icons.bookmark_outline),
                      number: cnts.$4,
                      text: 'Notes',
                      onPressed: () {
                        infoProvider.updateFilter(
                          const InformationFilter(
                            types: {InformationType.note},
                          ),
                        );
                        navProvider.navigateTo(MainTab.library);
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CustomGridItem extends StatelessWidget {
  final int number;
  final String text;
  final Icon icon;
  final VoidCallback onPressed;

  const _CustomGridItem({
    required this.icon,
    required this.text,
    required this.number,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              icon,
              const SizedBox(height: 4),
              Text(
                number.toString(),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                text,
                style: TextStyle(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withAlpha(178),
                ),
                softWrap: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
