import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'core/utils/app_scaffold_messenger.dart';
import 'core/providers/app_settings_provider.dart';
import 'features/navigation/screens/main_navigation_screen.dart';
import 'features/information/models/information.dart';
import 'features/information/providers/information_provider.dart';
import 'features/statistics/providers/information_stats_provider.dart';
import 'features/information/screens/information_form_screen.dart';
import 'features/information/screens/information_detail_screen.dart';
import 'features/settings/screens/settings_screen.dart';
import 'features/navigation/providers/main_navigation_provider.dart';
import 'features/backup/providers/auth_provider.dart';
import 'features/backup/providers/backup_provider.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => InformationStatsProvider()),
        ChangeNotifierProvider(create: (_) => MainNavigationProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => AppSettingsProvider()),
      ],
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (ctx) => InformationProvider(
              ctx.read<InformationStatsProvider>(),
            ),
          ),
          ChangeNotifierProxyProvider<AuthProvider, BackupProvider>(
            create: (_) => BackupProvider(),
            update: (_, auth, backup) {
              backup!.updateAuthUser(auth.user);
              return backup;
            },
          ),
        ],
        child: Consumer<AppSettingsProvider>(
          builder: (_, settings, _) {
            return MaterialApp(
              title: 'Recall',
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: settings.themeMode,
              scaffoldMessengerKey: AppScaffoldMessenger.messengerKey,
              debugShowCheckedModeBanner: false,
              home: const MainNavigationScreen(),
              routes: {
                SettingsScreen.routeName: (_) => const SettingsScreen(),
                InformationFormScreen.routeName: (ctx) {
                  final args =
                      ModalRoute.of(ctx)?.settings.arguments
                          as Map<String, dynamic>?;

                  final initialType = args?['initialType'] as InformationType?;
                  final information = args?['information'] as Information?;

                  return InformationFormScreen(
                    initialType: initialType,
                    information: information,
                  );
                },
                InformationDetailScreen.routeName: (ctx) {
                  final infoId =
                      ModalRoute.of(ctx)?.settings.arguments as String;
                  return InformationDetailScreen(
                    infoId: infoId,
                  );
                },
              },
            );
          },
        ),
      ),
    );
  }
}
