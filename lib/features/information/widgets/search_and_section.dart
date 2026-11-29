import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/information.dart';
import '../providers/information_provider.dart';
import '../../../core/widgets/custom_search_bar.dart';

class SearchAndFilterSection extends StatefulWidget {
  final bool disable;

  const SearchAndFilterSection({
    super.key,
    this.disable = false,
  });

  @override
  State<SearchAndFilterSection> createState() => _SearchAndFilterSectionState();
}

class _SearchAndFilterSectionState extends State<SearchAndFilterSection> {
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Selector<InformationProvider, String>(
            selector: (_, p) => p.filter.searchQuery,
            builder: (_, query, _) => CustomSearchBar(
              text: query,
              hintText: 'Search your collection...',
              disable: widget.disable,
              onChanged: _onSearchChanged,
              trailing: [
                IconButton(
                  onPressed: widget.disable ? null : _handleFilterOptions,
                  icon: const Icon(Icons.tune),
                ),
              ],
            ),
          ),
        ),
        const SliverToBoxAdapter(
          child: SizedBox(height: 8),
        ),
        Selector<InformationProvider, Set<InformationType>>(
          selector: (_, p) => p.filter.types,
          builder: (context, types, _) {
            final shouldDisable = types.length > 1;
            return SliverToBoxAdapter(
              child: Wrap(
                spacing: 2,
                children: [
                  _TypeFilterChip(
                    label: const Text('All'),
                    selected: types.isEmpty,
                    disable: shouldDisable || widget.disable,
                    onSelected: () => _setSelectedType(types.firstOrNull, null),
                  ),
                  for (int i = 0; i < 4; ++i) ...[
                    _TypeFilterChip(
                      label: Text(
                        '${InformationType.values[i].name[0].toUpperCase()}${InformationType.values[i].name.substring(1)}s',
                      ),
                      selected: types.firstOrNull == InformationType.values[i],
                      disable: shouldDisable || widget.disable,
                      onSelected: () => _setSelectedType(
                        types.firstOrNull,
                        InformationType.values[i],
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();

    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;

      context.read<InformationProvider>().updateSearchQuery(query);
    });
  }

  void _setSelectedType(
    InformationType? currSelected,
    InformationType? type,
  ) {
    if (currSelected != type) {
      final p = context.read<InformationProvider>();
      p.updateFilter(
        p.filter.copyWith(
          types: type != null ? {type} : {},
        ),
      );
    }
  }

  Future<void> _handleFilterOptions() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      constraints: const BoxConstraints(maxWidth: 600),
      builder: (ctx) {
        return const Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            bottom: 24,
          ),
          child: FilterOptionSheetWidget(),
        );
      },
    );
  }
}

class FilterOptionSheetWidget extends StatelessWidget {
  const FilterOptionSheetWidget({super.key});

  void _selectType(
    InformationProvider p,
    InformationType? type,
  ) {
    final types = p.filter.types;

    if (type == null) {
      if (types.isNotEmpty) {
        p.updateFilter(p.filter.copyWith(types: {}));
      }
      return;
    }

    if (!types.contains(type)) {
      if (types.length == InformationType.values.length - 1) {
        p.updateFilter(p.filter.copyWith(types: {}));
      } else {
        p.updateFilter(p.filter.copyWith(types: {...types, type}));
      }
    }
  }

  void _unselectType(InformationProvider p, InformationType type) {
    final types = p.filter.types;

    if (types.contains(type)) {
      final newTypes = {...types};
      newTypes.remove(type);
      p.updateFilter(p.filter.copyWith(types: newTypes));
    }
  }

  void _clearFilter(InformationProvider p) {
    if (p.isFilterActive) {
      p.updateFilter(const InformationFilter());
    }
  }

  @override
  Widget build(BuildContext context) {
    const textStyle = TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w500,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Filtering options',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Selector<InformationProvider, bool>(
              selector: (_, p) => p.isFilterActive,
              builder: (ctx, isFilterActive, _) {
                final p = ctx.read<InformationProvider>();
                return TextButton.icon(
                  onPressed: isFilterActive ? () => _clearFilter(p) : null,
                  label: const Text('Reset filters'),
                  icon: const Icon(Icons.restore),
                  iconAlignment: IconAlignment.end,
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Divider(
          radius: BorderRadius.all(Radius.circular(24)),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Sort by',
              style: textStyle,
            ),
            Selector<InformationProvider, InformationSortOrder>(
              selector: (_, p) => p.filter.sortOrder,
              builder: (context, sortOrder, _) {
                final p = context.read<InformationProvider>();
                return DropdownMenu(
                  dropdownMenuEntries: const [
                    DropdownMenuEntry(
                      value: InformationSortOrder.newestFirst,
                      label: 'Newest first',
                    ),
                    DropdownMenuEntry(
                      value: InformationSortOrder.oldestFirst,
                      label: 'Oldest first',
                    ),
                  ],
                  selectOnly: true,
                  initialSelection: sortOrder,
                  onSelected: (option) {
                    if (option != null && option != sortOrder) {
                      p.updateFilter(p.filter.copyWith(sortOrder: option));
                    }
                  },
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Information types',
          style: textStyle,
        ),
        const SizedBox(height: 12),
        Selector<InformationProvider, Set<InformationType>>(
          selector: (_, p) => p.filter.types,
          builder: (c, types, p) {
            final p = c.read<InformationProvider>();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 4,
                  children: [
                    _TypeFilterChip(
                      label: const Text('All'),
                      selected: types.isEmpty,
                      onSelected: () => _selectType(p, null),
                    ),
                    for (int i = 0; i < 4; ++i) ...[
                      _TypeFilterChip(
                        label: Text(
                          '${InformationType.values[i].name[0].toUpperCase()}${InformationType.values[i].name.substring(1)}s',
                        ),
                        selected: types.contains(InformationType.values[i]),
                        onSelected: () =>
                            _selectType(p, InformationType.values[i]),
                        onUnselected: () =>
                            _unselectType(p, InformationType.values[i]),
                      ),
                    ],
                  ],
                ),
                if (types.isEmpty ||
                    types.contains(InformationType.claim)) ...const [
                  SizedBox(height: 12),
                  _ClaimStatusFilterSection(headingStyle: textStyle),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ClaimStatusFilterSection extends StatelessWidget {
  final TextStyle headingStyle;

  const _ClaimStatusFilterSection({
    required this.headingStyle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Claim statuses',
          style: headingStyle,
        ),
        const SizedBox(height: 12),
        Selector<InformationProvider, Set<ClaimStatus>>(
          selector: (_, p) => p.filter.claimStatuses,
          builder: (ctx, statuses, _) {
            final p = ctx.read<InformationProvider>();

            return Wrap(
              spacing: 4,
              children: [
                _TypeFilterChip(
                  label: const Text('All'),
                  selected: statuses.isEmpty,
                  onSelected: () => _selectStatus(p, null),
                ),
                for (int i = 0; i < 4; ++i) ...[
                  _TypeFilterChip(
                    label: Text(
                      '${ClaimStatus.values[i].name[0].toUpperCase()}${ClaimStatus.values[i].name.substring(1)}',
                    ),
                    selected: statuses.contains(ClaimStatus.values[i]),
                    onSelected: () => _selectStatus(p, ClaimStatus.values[i]),
                    onUnselected: () =>
                        _unselectStatus(p, ClaimStatus.values[i]),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  void _selectStatus(
    InformationProvider p,
    ClaimStatus? status,
  ) {
    final statuses = p.filter.claimStatuses;

    if (status == null) {
      if (statuses.isNotEmpty) {
        p.updateFilter(p.filter.copyWith(claimStatuses: {}));
      }
      return;
    }

    if (!statuses.contains(status)) {
      if (statuses.length == InformationType.values.length - 1) {
        p.updateFilter(p.filter.copyWith(claimStatuses: {}));
      } else {
        p.updateFilter(p.filter.copyWith(claimStatuses: {...statuses, status}));
      }
    }
  }

  void _unselectStatus(InformationProvider p, ClaimStatus status) {
    final statuses = p.filter.claimStatuses;

    if (statuses.contains(status)) {
      final newTypes = {...statuses};
      newTypes.remove(status);
      p.updateFilter(p.filter.copyWith(claimStatuses: newTypes));
    }
  }
}

class _TypeFilterChip extends StatelessWidget {
  final Widget label;
  final bool selected;
  final bool disable;
  final VoidCallback onSelected;
  final VoidCallback? onUnselected;

  const _TypeFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.onUnselected,
    this.disable = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      color: disable
          ? theme.disabledColor
          : selected
          ? theme.brightness == Brightness.dark
                ? Colors.blueGrey
                : Colors.blueGrey.shade100
          : null,
      shape: selected || disable
          ? const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
            )
          : null,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: disable
            ? null
            : selected
            ? onUnselected
            : onSelected,
        child: Padding(
          padding: const EdgeInsetsGeometry.symmetric(
            horizontal: 12,
            vertical: 6,
          ),
          child: label,
        ),
      ),
    );
  }
}
