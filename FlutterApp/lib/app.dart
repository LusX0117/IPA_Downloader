import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models/app_settings.dart';
import 'state/app_state.dart';
import 'views/main_shell.dart';

class IpaDownloaderApp extends StatelessWidget {
  const IpaDownloaderApp({super.key});

  static const _seed = Color(0xFF2F6FED);

  ThemeData _buildTheme(Brightness brightness) => ThemeData(
        useMaterial3: true,
        colorSchemeSeed: _seed,
        brightness: brightness,
        fontFamily: 'System',
      );

  @override
  Widget build(BuildContext context) {
    final mode = context.watch<AppState>().settings.themeMode;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'IPA Downloader',
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: switch (mode) {
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
        AppThemeMode.system => ThemeMode.system,
      },
      home: const MainShell(),
    );
  }
}
