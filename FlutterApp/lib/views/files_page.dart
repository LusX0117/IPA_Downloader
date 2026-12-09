import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/ipa_file.dart';
import '../state/app_state.dart';

class FilesPage extends StatelessWidget {
  const FilesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('本地 IPA', style: TextStyle(fontSize: 22)),
                    const SizedBox(height: 4),
                    Text(
                      state.settings.outputDirectory,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: state.openDownloadsFolder,
                icon: const Icon(Icons.folder_open_outlined),
                label: const Text('打开目录'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => state.refreshLocalFiles(),
                icon: const Icon(Icons.refresh_outlined),
                label: const Text('刷新'),
              ),
            ],
          ),
        ),
        Expanded(
          child: state.localFiles.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.folder_off_outlined, size: 48),
                      SizedBox(height: 12),
                      Text('还没有下载 IPA'),
                      Text(
                        '到「搜索与下载」里找一个应用开始吧。',
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: state.localFiles.length,
                  itemBuilder: (context, index) {
                    final file = state.localFiles[index];
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.folder_zip_outlined),
                        title: Text(file.name),
                        subtitle: Text(
                          '版本 ${file.versionText} · 最低 iOS ${file.minIosText}\n'
                          '${file.sizeText} · ${file.dateText}',
                        ),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (state.supportsShareSheet)
                              IconButton(
                                tooltip: '分享',
                                icon: const Icon(Icons.share_outlined),
                                onPressed: () => state.shareFile(file),
                              )
                            else ...[
                              IconButton(
                                tooltip: '打开文件',
                                icon: const Icon(Icons.open_in_new_outlined),
                                onPressed: () => state.openFile(file),
                              ),
                              IconButton(
                                tooltip: '复制路径',
                                icon: const Icon(Icons.copy_outlined),
                                onPressed: () => state.copyPath(file),
                              ),
                            ],
                            IconButton(
                              tooltip: '在文件管理器显示',
                              icon: const Icon(Icons.folder_open_outlined),
                              onPressed: () => state.revealInFileManager(file),
                            ),
                            IconButton(
                              tooltip: '删除',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _confirmDelete(context, state, file),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          color: Theme.of(context).colorScheme.surface,
          child: Text(
            state.supportsShareSheet
                ? '分享说明：在系统分享面板中选择分享目标，可通过 AirDrop 发送到其他设备。IPA 能否直接安装，取决于 iOS 版本与签名方式。'
                : 'Windows 没有系统分享面板：可打开文件、在文件管理器中定位，或复制路径发送到其他设备。IPA 能否直接安装，取决于 iOS 版本与签名方式。',
            style: const TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }

  void _confirmDelete(BuildContext context, AppState state, IpaFile file) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除 IPA'),
        content: Text('确定删除「${file.name}」吗？文件会从磁盘移除，此操作不可恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              state.deleteLocalFile(file);
              Navigator.of(context).pop();
            },
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }
}
