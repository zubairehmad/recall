import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/providers/app_settings_provider.dart';
import '../../../core/widgets/custom_sliver_app_bar.dart';

class SettingsScreen extends StatelessWidget {
  static const routeName = '/settings';

  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const CustomSliverAppBar(title: 'Settings'),
          const SliverToBoxAdapter(
            child: SizedBox(height: 38),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Selector<AppSettingsProvider, ThemeMode>(
                selector: (_, p) => p.themeMode,
                builder: (ctx, themeMode, _) => Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'App Theme',
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _getSubtext(themeMode),
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                    DropdownMenu(
                      dropdownMenuEntries: const [
                        DropdownMenuEntry(
                          value: ThemeMode.system,
                          label: 'Default',
                        ),
                        DropdownMenuEntry(
                          value: ThemeMode.dark,
                          label: 'Dark',
                        ),
                        DropdownMenuEntry(
                          value: ThemeMode.light,
                          label: 'Light',
                        ),
                      ],
                      selectOnly: true,
                      initialSelection: themeMode,
                      onSelected: (newMode) {
                        if (newMode != null) {
                          ctx.read<AppSettingsProvider>().setThemeMode(
                            newMode,
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getSubtext(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.dark => 'Dark mode',
      ThemeMode.light => 'Light mode',
      ThemeMode.system => 'System default',
    };
  }
}
