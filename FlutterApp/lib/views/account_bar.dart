import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'login_dialog.dart';
import 'ui_kit.dart';

class AccountBar extends StatelessWidget {
  const AccountBar({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final account = state.account;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: Border.all(color: scheme.outlineVariant.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            if (state.isCheckingAuth) ...[
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 12),
              const Text('正在检查 Apple 账号登录状态…'),
            ] else if (account != null) ...[
              _Avatar(name: account.displayName),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        account.displayName,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      InfoTag(
                        icon: Icons.check_circle_rounded,
                        text: '已登录',
                        color: AppPalette.success,
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    account.email ?? 'Apple 账号已连接',
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              if (account.storefront != null)
                InfoTag(
                  icon: Icons.storefront_outlined,
                  text: '商店 ${account.storefront!}',
                  color: AppPalette.cyan,
                ),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: () => state.logout(),
                child: const Text('退出'),
              ),
            ] else ...[
              _Avatar(name: '?', inactive: true),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    '尚未登录 Apple 账号',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '登录后即可搜索和下载应用',
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => const LoginDialog(),
                ),
                icon: const Icon(Icons.login_rounded, size: 16),
                label: const Text('登录账号'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String name;
  final bool inactive;

  const _Avatar({required this.name, this.inactive = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        gradient: inactive ? null : AppPalette.brandGradient,
        color: inactive ? scheme.surfaceVariant : null,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: inactive
              ? scheme.outlineVariant.withOpacity(0.5)
              : Colors.white.withOpacity(0.2),
        ),
      ),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: inactive ? scheme.onSurfaceVariant : Colors.white,
          ),
        ),
      ),
    );
  }
}
