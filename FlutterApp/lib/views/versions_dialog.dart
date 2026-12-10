import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/store_app.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'ui_kit.dart';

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
    final scheme = Theme.of(context).colorScheme;

    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      actionsPadding: const EdgeInsets.fromLTRB(24, 8, 20, 20),
      title: Row(
        children: [
          AppIconTile(name: widget.app.name, seed: widget.app.appId, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${widget.app.name} 可用版本',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '按发布时间倒序，最多显示 20 个',
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 620,
        height: 420,
        child: state.isLoadingVersions
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 14),
                    Text('正在读取版本元数据…'),
                  ],
                ),
              )
            : state.versions.isEmpty
                ? const EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: '没有找到可用版本',
                    message: '该应用暂时没有可列出的历史版本。',
                  )
                : ListView.separated(
                    itemCount: state.versions.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final version = state.versions[index];
                      final title = version.displayVersion.isEmpty
                          ? 'ID ${version.externalVersionId}'
                          : version.displayVersion;
                      final subtitle = version.releaseDate.isEmpty
                          ? '最低 iOS ${version.minimumOsVersion}'
                          : '最低 iOS ${version.minimumOsVersion} · ${version.releaseDate}';
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surfaceVariant.withOpacity(0.35),
                          borderRadius: BorderRadius.circular(AppRadii.md),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: AppPalette.brandStart.withOpacity(0.10),
                                borderRadius: BorderRadius.circular(AppRadii.sm),
                              ),
                              child: const Icon(
                                Icons.label_outlined,
                                size: 16,
                                color: AppPalette.brandStart,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    subtitle,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            FilledButton.icon(
                              onPressed: () {
                                state.startDownload(
                                  app: widget.app,
                                  version: version,
                                );
                                Navigator.of(context).pop();
                              },
                              icon: const Icon(Icons.download_rounded, size: 15),
                              label: const Text('下载'),
                            ),
                          ],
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
