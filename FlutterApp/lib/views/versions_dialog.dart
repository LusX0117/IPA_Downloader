import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/store_app.dart';
import '../state/app_state.dart';

class VersionsDialog extends StatefulWidget {
  final StoreApp app;

  const VersionsDialog({super.key, required this.app});

  @override
  State<VersionsDialog> createState() => _VersionsDialogState();
}

class _VersionsDialogState extends State<VersionsDialog> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppState>().loadVersions(widget.app);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return AlertDialog(
      title: Text('${widget.app.name} 可用版本'),
      content: SizedBox(
        width: 620,
        height: 420,
        child: state.isLoadingVersions
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('正在读取版本元数据…'),
                  ],
                ),
              )
            : ListView.builder(
                itemCount: state.versions.length,
                itemBuilder: (context, index) {
                  final version = state.versions[index];
                  final title = version.displayVersion.isEmpty
                      ? 'ID ${version.externalVersionId}'
                      : version.displayVersion;
                  final subtitle = version.releaseDate.isEmpty
                      ? '最低 iOS ${version.minimumOsVersion}'
                      : '最低 iOS ${version.minimumOsVersion} · ${version.releaseDate}';
                  return ListTile(
                    title: Text(title),
                    subtitle: Text(subtitle),
                    trailing: FilledButton.tonal(
                      onPressed: () {
                        state.startDownload(app: widget.app, version: version);
                        Navigator.of(context).pop();
                      },
                      child: const Text('下载'),
                    ),
                  );
                },
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('关闭'),
        ),
      ],
    );
  }
}
