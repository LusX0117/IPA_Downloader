import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/ipa_file.dart';
import '../state/app_state.dart';

class DownloadCompleteDialog extends StatelessWidget {
  final IpaFile file;

  const DownloadCompleteDialog({super.key, required this.file});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.check_circle, color: Colors.green),
          SizedBox(width: 10),
          Text('下载完成'),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              file.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              '版本 ${file.versionText} · 最低 iOS ${file.minIosText} · ${file.sizeText}',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
          ],
        ),
      ),
      actions: [
        if (state.supportsShareSheet)
          OutlinedButton.icon(
            onPressed: () => state.shareFile(file),
            icon: const Icon(Icons.share_outlined),
            label: const Text('分享'),
          )
        else ...[
          OutlinedButton.icon(
            onPressed: () => state.openFile(file),
            icon: const Icon(Icons.open_in_new_outlined),
            label: const Text('打开文件'),
          ),
          OutlinedButton.icon(
            onPressed: () => state.copyPath(file),
            icon: const Icon(Icons.copy_outlined),
            label: const Text('复制路径'),
          ),
        ],
        OutlinedButton.icon(
          onPressed: () => state.revealInFileManager(file),
          icon: const Icon(Icons.folder_open_outlined),
          label: const Text('在文件管理器显示'),
        ),
        FilledButton(
          onPressed: () {
            state.clearCompletedFile();
            Navigator.of(context).pop();
          },
          child: const Text('完成'),
        ),
      ],
    );
  }
}
