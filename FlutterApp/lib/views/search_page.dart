import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/download_task.dart';
import '../state/app_state.dart';
import 'account_bar.dart';
import 'download_complete_dialog.dart';
import 'log_panel.dart';
import 'login_dialog.dart';
import 'versions_dialog.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _searchController = TextEditingController();
  String? _shownCompletionPath;

  @override
  void initState() {
    super.initState();
    _searchController.text = context.read<AppState>().searchText;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final active = state.activeTask;
    final completed = state.completedFile;

    if (completed != null && completed.path != _shownCompletionPath) {
      _shownCompletionPath = completed.path;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showDialog(
          context: context,
          builder: (_) => DownloadCompleteDialog(file: completed),
        );
      });
    }

    return Column(
      children: [
        const AccountBar(),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => state.searchText = value,
                  onSubmitted: (_) => state.search(),
                  decoration: const InputDecoration(
                    hintText: '应用名称、App Store 链接或 App ID（多个用逗号分隔）',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(
                onPressed: state.isBusy ? null : () => state.search(),
                child: const Text('搜索'),
              ),
            ],
          ),
        ),
        _ProgressSection(task: active, busyTitle: state.isBusy ? state.busyTitle : ''),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: state.results.length,
            itemBuilder: (context, index) {
              final app = state.results[index];
              final selected = state.selectedIds.contains(app.appId);
              return Card(
                child: ListTile(
                  leading: Checkbox(
                    value: selected,
                    onChanged: (value) =>
                        state.toggleSelection(app.appId, value ?? false),
                  ),
                  title: Text(app.name),
                  subtitle: Text(
                    app.bundleId.isEmpty
                        ? 'ID ${app.appId}'
                        : 'ID ${app.appId} · ${app.bundleId}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(app.version),
                      const SizedBox(width: 12),
                      FilledButton.tonal(
                        onPressed: state.account == null || state.isBusy
                            ? null
                            : () => state.startDownload(app: app),
                        child: const Text('下载最新版'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () => showDialog(
                          context: context,
                          builder: (_) => VersionsDialog(app: app),
                        ),
                        child: const Text('选版本'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            children: [
              FilledButton.tonal(
                onPressed: state.selectedIds.isEmpty ||
                        state.account == null ||
                        state.isBusy
                    ? null
                    : () => state.startDownloadSelected(),
                child: Text('下载选中最新版（${state.selectedIds.length}）'),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: state.selectedIds.isEmpty
                    ? null
                    : () => state.clearSelection(),
                child: const Text('清空选择'),
              ),
              const Spacer(),
              Text('共 ${state.results.length} 个结果'),
            ],
          ),
        ),
        const SizedBox(height: 160, child: LogPanel()),
      ],
    );
  }
}

class _ProgressSection extends StatelessWidget {
  final DownloadTask? task;
  final String busyTitle;

  const _ProgressSection({required this.task, required this.busyTitle});

  @override
  Widget build(BuildContext context) {
    final currentTask = task;
    if (currentTask == null && busyTitle.isEmpty) {
      return const SizedBox.shrink();
    }
    if (currentTask == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        child: Row(
          children: [
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 10),
            Text(busyTitle),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('正在下载 ${currentTask.app.name}'),
              const Spacer(),
              if (currentTask.speedDescription.isNotEmpty)
                Text(currentTask.speedDescription),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: () =>
                    context.read<AppState>().cancelDownload(currentTask.id),
                child: const Text('取消'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(value: currentTask.progress),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(currentTask.progressDescription),
              const Spacer(),
              Text(currentTask.message),
            ],
          ),
        ],
      ),
    );
  }
}
