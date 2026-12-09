import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';

import '../models/app_settings.dart';
import '../state/app_state.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final settings = state.settings;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('下载', style: TextStyle(fontSize: 17)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: SelectableText(settings.outputDirectory)),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: () async {
                        final path = await FilePicker.platform.getDirectoryPath();
                        if (path != null) await state.setOutputDirectory(path);
                      },
                      child: const Text('选择…'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('文件名包含 App ID'),
                  value: settings.includeAppId,
                  onChanged: (value) =>
                      state.updateSettings(includeAppId: value),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('文件名包含最低 iOS 版本'),
                  value: settings.includeMinIos,
                  onChanged: (value) =>
                      state.updateSettings(includeMinIos: value),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('文件名包含 Apple 账号'),
                  value: settings.includeAccount,
                  onChanged: (value) =>
                      state.updateSettings(includeAccount: value),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: state.openDownloadsFolder,
                  icon: const Icon(Icons.folder_open_outlined),
                  label: const Text('打开下载目录'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('外观', style: TextStyle(fontSize: 17)),
                const SizedBox(height: 12),
                SegmentedButton<AppThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: AppThemeMode.system,
                      icon: Icon(Icons.brightness_auto_outlined),
                      label: Text('跟随系统'),
                    ),
                    ButtonSegment(
                      value: AppThemeMode.light,
                      icon: Icon(Icons.light_mode_outlined),
                      label: Text('浅色'),
                    ),
                    ButtonSegment(
                      value: AppThemeMode.dark,
                      icon: Icon(Icons.dark_mode_outlined),
                      label: Text('深色'),
                    ),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (selection) {
                    if (selection.isNotEmpty) {
                      state.setThemeMode(selection.first);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('运行环境', style: TextStyle(fontSize: 17)),
                const SizedBox(height: 12),
                _InfoRow(
                  label: '系统代理',
                  child: FutureBuilder<String?>(
                    future: state.currentProxy(),
                    builder: (context, snapshot) => Text(
                      snapshot.data ?? '未检测到',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                  ),
                ),
                _InfoRow(
                  label: '下载引擎',
                  child: Text(
                    state.engineDescription,
                    style: TextStyle(
                      color: state.enginePath == null ? Colors.red : null,
                    ),
                  ),
                ),
                const _InfoRow(
                  label: '数据存储',
                  child: Text('Apple 凭据由 ipatool 管理；口令存于本机凭据存储'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text('关于', style: TextStyle(fontSize: 17)),
                SizedBox(height: 12),
                Text(
                  '本项目由 IPA Downloader 脚本衍生而来，使用 Flutter 构建 macOS 与 Windows 桌面界面，'
                  '复用项目内置的 ipatool-cpp 下载引擎，支持搜索、版本选择、下载队列与本地 IPA 管理。',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final Widget child;

  const _InfoRow({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 90, child: Text(label)),
          Expanded(child: child),
        ],
      ),
    );
  }
}
