import 'package:flutter/material.dart';

class CustomSearchBar extends StatelessWidget {
  final String hintText;
  final bool disable;
  final List<Widget>? trailing;
  final void Function(String)? onChanged;

  const CustomSearchBar({
    super.key,
    required this.hintText,
    this.trailing,
    this.disable = false,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface.withAlpha(160);

    return SearchBar(
      leading: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Icon(
          Icons.search,
          color: color,
        ),
      ),
      enabled: !disable,
      trailing: trailing,
      hintText: hintText,
      onChanged: onChanged,
      hintStyle: WidgetStateProperty.all(
        TextStyle(color: color),
      ),
    );
  }
}
