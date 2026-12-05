import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'filtering_chips.dart';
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
              elevation: 2,
              text: query,
              hintText: 'Search your collection...',
              disable: widget.disable,
              onChanged: _onSearchChanged,
              trailing: [
                Selector<InformationProvider, bool>(
                  selector: (_, p) =>
                      p.filter.claimStatuses.isNotEmpty ||
                      p.filter.sortOrder !=
                          InformationFilter.defaultSortOrder ||
                      p.filter.types.isNotEmpty,
                  builder: (ctx, shouldShow, _) {
                    if (!shouldShow) {
                      return const SizedBox.shrink();
                    }

                    return Tooltip(
                      message: 'Clear filters',
                      child: IconButton(
                        onPressed: () {
                          ctx.read<InformationProvider>().updateFilter(
                            const InformationFilter(),
                          );
                        },
                        icon: const Icon(
                          Icons.filter_alt_off_outlined,
                          color: Colors.red,
                        ),
                      ),
                    );
                  },
                ),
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
        SliverToBoxAdapter(
          child: Selector<InformationProvider, bool>(
            selector: (_, p) => p.informationList.isEmpty && !p.filter.isActive,
            builder: (_, isEmpty, _) => FilteringChips(
              selector: (_, p) => p.filter.types,
              allowSelectMultiple: false,
              disable: (p) =>
                  isEmpty ||
                  p.filter.claimStatuses.isNotEmpty ||
                  p.filter.types.length > 1,
            ),
          ),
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
        FilteringChips(
          headingText: 'Information types',
          selector: (_, p) => p.filter.types,
        ),
        const SizedBox(height: 12),
        Selector<InformationProvider, bool>(
          selector: (_, p) =>
              p.filter.types.isNotEmpty &&
              !p.filter.types.contains(InformationType.claim),
          builder: (_, disable, _) => FilteringChips(
            headingText: 'Claim statuses',
            disable: (_) => disable,
            selector: (_, p) => p.filter.claimStatuses,
          ),
        ),
      ],
    );
  }

  void _clearFilter(InformationProvider p) {
    if (p.isFilterActive) {
      p.updateFilter(const InformationFilter());
    }
  }
}
