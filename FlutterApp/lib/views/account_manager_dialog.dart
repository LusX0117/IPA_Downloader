import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/account_profile.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'login_dialog.dart';
import 'ui_kit.dart';

/// 多账号管理弹窗：列出所有账号、一键切换、删除、添加。
class AccountManagerDialog extends StatelessWidget {
  const AccountManagerDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: const Text('Apple 账号'),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '添加多个账号，一键切换不同区服下载应用。',
              style: TextStyle(
                fontSize: 11,
                color: scheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 14),
            if (state.accounts.isEmpty)
              _empty(context, scheme)
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (final profile in state.accounts)
                        _AccountRow(profile: profile),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 14),
            Text(
              '账号凭据保存在各自独立目录，切换账号即切换 App Store 区服。',
              style: TextStyle(
                fontSize: 10,
                color: scheme.onSurfaceVariant.withOpacity(0.75),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
            showDialog(
              context: context,
              builder: (_) => const LoginDialog(),
            );
          },
          child: const Text('添加账号'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('完成'),
        ),
      ],
    );
  }

  Widget _empty(BuildContext context, ColorScheme scheme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28),
      decoration: BoxDecoration(
        color: scheme.surfaceVariant.withOpacity(0.35),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Column(
        children: [
          Icon(Icons.person_off_outlined, size: 34, color: scheme.onSurfaceVariant),
          const SizedBox(height: 10),
          const Text('还没有添加账号', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            '点击「添加账号」登录 Apple ID，登录后自动识别区服。',
            style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  final AccountProfile profile;

  const _AccountRow({required this.profile});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final active = profile.id == state.activeAccountId;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(
          color: active
              ? scheme.primary.withOpacity(0.5)
              : scheme.outlineVariant.withOpacity(0.5),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: active ? AppPalette.brandGradient : null,
              color: active ? null : scheme.surfaceVariant,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                profile.displayName.isEmpty ? '?' : profile.displayName[0].toUpperCase(),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: active ? Colors.white : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        profile.displayName,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (active) ...[
                      const SizedBox(width: 6),
                      InfoTag(icon: Icons.check_circle_rounded, text: '当前', color: AppPalette.success),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  profile.email ?? profile.id,
                  style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          InfoTag(icon: Icons.public_outlined, text: profile.regionLabel, color: AppPalette.cyan),
          const SizedBox(width: 8),
          if (!active)
            OutlinedButton(
              onPressed: () => state.switchAccount(profile.id),
              child: const Text('切换'),
            ),
          IconButton(
            tooltip: '删除账号',
            onPressed: () => _confirmDelete(context, profile, state),
            icon: Icon(Icons.delete_outline, size: 18, color: scheme.error),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, AccountProfile profile, AppState state) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除账号'),
        content: Text('删除后「${profile.displayName}」的登录凭据将被移除，需要重新登录才能再次使用。'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () {
              Navigator.of(ctx).pop();
              state.deleteAccount(profile.id);
            },
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }
}
