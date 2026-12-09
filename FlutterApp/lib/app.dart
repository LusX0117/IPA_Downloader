import 'package:flutter/material.dart';

import 'views/main_shell.dart';

class IpaDownloaderApp extends StatelessWidget {
  const IpaDownloaderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'IPA Downloader',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF2F6FED),
        fontFamily: 'System',
      ),
      home: const MainShell(),
    );
  }
}
