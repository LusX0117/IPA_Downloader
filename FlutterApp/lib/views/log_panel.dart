import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';

class LogPanel extends StatelessWidget {
  const LogPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.fromLTRB(24, 0, 24, 12),
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: scheme.outlineVariant.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: AppPalette.brandStart.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: const Icon(
                  Icons.terminal_rounded,
                  size: 14,
                  color: AppPalette.brandStart,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                '运行日志',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              if (state.logs.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: scheme.surfaceVariant.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Text(
                    '${state.logs.length}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              const Spacer(),
              TextButton.icon(
                onPressed: state.logs.isEmpty ? null : state.copyLogs,
                icon: const Icon(Icons.copy_outlined, size: 14),
                label: const Text('复制'),
              ),
              TextButton.icon(
                onPressed: state.logs.isEmpty
                    ? null
                    : () {
                        state.logs.clear();
                        state.notifyListeners();
                      },
                icon: const Icon(Icons.delete_sweep_outlined, size: 14),
                label: const Text('清空'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Expanded(
            child: state.logs.isEmpty
                ? Center(
                    child: Text(
                      '暂无日志',
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : Scrollbar(
                    thumbVisibility: true,
                    child: ListView.builder(
                      padding: const EdgeInsets.only(right: 6),
                      itemCount: state.logs.length,
                      itemBuilder: (context, index) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 1),
                        child: SelectableText(
                          state.logs[index],
                          style: TextStyle(
                            fontSize: 10.5,
                            fontFamily: 'Consolas',
                            color: scheme.onSurfaceVariant,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
