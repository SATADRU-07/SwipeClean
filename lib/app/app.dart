import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/services/preferences_service.dart';
import '../core/theme/app_theme.dart';
import 'app_config.dart';
import 'router.dart';

final themeModeProvider = StateProvider<ThemeMode>((ref) {
  final saved = ref.watch(preferencesServiceProvider).themeMode;
  return switch (saved) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
});

class SwipeCleanApp extends ConsumerWidget {
  const SwipeCleanApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
