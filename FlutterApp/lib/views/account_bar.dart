import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import 'login_dialog.dart';

class AccountBar extends StatelessWidget {
  const AccountBar({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final account = state.account;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      color: Theme.of(context).colorScheme.surface,
      child: Row(
        children: [
          if (state.isCheckingAuth) ...[
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            const Text('正在检查 Apple 账号登录状态…'),
          ] else if (account != null) ...[
            const Icon(Icons.account_circle),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  account.displayName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (account.email != null)
                  Text(
                    account.email!,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
              ],
            ),
            const Spacer(),
            if (account.storefront != null)
              Text(
                '商店：${account.storefront}',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.outline,
                ),
              ),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed: () => state.logout(),
              child: const Text('退出'),
            ),
          ] else ...[
            const Icon(Icons.account_circle_outlined),
            const SizedBox(width: 12),
            const Text('未登录 Apple 账号'),
            const Spacer(),
            FilledButton(
              onPressed: () => showDialog(
                context: context,
                builder: (_) => const LoginDialog(),
              ),
              child: const Text('登录'),
            ),
          ],
        ],
      ),
    );
  }
}
