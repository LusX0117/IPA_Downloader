import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models/app_settings.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'views/main_shell.dart';

class IpaDownloaderApp extends StatelessWidget {
  const IpaDownloaderApp({super.key});

  @override
  Widget build(BuildContext context) {
    final mode = context.watch<AppState>().settings.themeMode;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'IPA Studio',
      theme: AppTheme.build(Brightness.light),
      darkTheme: AppTheme.build(Brightness.dark),
      themeMode: switch (mode) {
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
        AppThemeMode.system => ThemeMode.system,
      },
      home: const MainShell(),
    );
  }
}
