import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:recall/features/information/models/information.dart';
import 'package:recall/features/information/providers/information_provider.dart';

class FilteringChips<T> extends StatelessWidget {
  final String? headingText;
  final bool allowSelectMultiple;
  final bool Function(InformationProvider)? disable;
  final Set<T> Function(BuildContext, InformationProvider) selector;

  const FilteringChips({
    super.key,
    required this.selector,
    this.headingText,
    this.disable,
    this.allowSelectMultiple = true,
  });

  void _updateFilter(InformationProvider p, Set<T> newSelected) {
    if (T == ClaimStatus) {
      if (newSelected.length == ClaimStatus.values.length) {
        p.updateFilter(p.filter.copyWith(claimStatuses: {}));
      } else {
        p.updateFilter(
          p.filter.copyWith(claimStatuses: newSelected as Set<ClaimStatus>),
        );
      }
    } else if (T == InformationType) {
      if (newSelected.length == InformationType.values.length) {
        p.updateFilter(p.filter.copyWith(types: {}));
      } else {
        p.updateFilter(
          p.filter.copyWith(types: newSelected as Set<InformationType>),
        );
      }
    }
  }

  void _handleSelected(InformationProvider p, Set<T> allSelected, T? curr) {
    if (curr == null) {
      _updateFilter(p, {});
      return;
    }

    if (allowSelectMultiple) {
      if (!allSelected.contains(curr)) {
        _updateFilter(p, {...allSelected, curr});
      }
    } else if (allSelected.firstOrNull != curr) {
      _updateFilter(p, {curr});
    }
  }

  void _handleUnselected(InformationProvider p, Set<T> allSelected, T curr) {
    if (allSelected.contains(curr)) {
      final newSelected = {...allSelected};
      newSelected.remove(curr);
      _updateFilter(p, newSelected);
    }
  }

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w500,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (headingText != null) ...[
          Text(headingText!, style: style),
          const SizedBox(height: 8),
        ],
        Selector<InformationProvider, Set<T>>(
          selector: selector,
          builder: (ctx, values, _) {
            final p = ctx.read<InformationProvider>();
            final shouldDisable = disable?.call(p) ?? false;

            return Wrap(
              spacing: 4,
              children: [
                _TypeFilterChip(
                  label: const Text('All'),
                  disable: shouldDisable,
                  selected: values.isEmpty,
                  onSelected: () => _handleSelected(p, {}, null),
                ),
                if (T == InformationType) ...[
                  for (int i = 0; i < InformationType.values.length; ++i)
                    _TypeFilterChip(
                      label: Text('${InformationType.values[i].displayName}s'),
                      disable: shouldDisable,
                      selected: values.contains(InformationType.values[i]),
                      onSelected: () => _handleSelected(
                        p,
                        p.filter.types as Set<T>,
                        InformationType.values[i] as T?,
                      ),
                      onUnselected: () => _handleUnselected(
                        p,
                        p.filter.types as Set<T>,
                        InformationType.values[i] as T,
                      ),
                    ),
                ] else if (T == ClaimStatus) ...[
                  for (int i = 0; i < ClaimStatus.values.length; ++i)
                    _TypeFilterChip(
                      label: Text(ClaimStatus.values[i].displayName),
                      disable: shouldDisable,
                      selected: values.contains(ClaimStatus.values[i]),
                      onSelected: () => _handleSelected(
                        p,
                        p.filter.claimStatuses as Set<T>,
                        ClaimStatus.values[i] as T?,
                      ),
                      onUnselected: () => _handleUnselected(
                        p,
                        p.filter.claimStatuses as Set<T>,
                        ClaimStatus.values[i] as T,
                      ),
                    ),
                ] else ...[
                  const Text(
                    'This is unsupported type, only ClaimStatus and InformationType are allowed!',
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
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
