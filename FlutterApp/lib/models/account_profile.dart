import 'dart:convert';

/// 一个已保存的 Apple 账号档案（多账号）。
///
/// ipatool-cpp 通过 HOME 环境变量定位 `~/.ipatool` 状态目录，
/// 因此每个账号分配独立 HOME 子目录即可实现多账号并存与一键切换。
class AccountProfile {
  final String id; // 邮箱小写，稳定标识
  final String? email;
  final String? name;
  final String? storefront; // US / JP / CN ...
  final String homeFolder; // 独立 HOME 目录名
  final DateTime addedAt;

  const AccountProfile({
    required this.id,
    this.email,
    this.name,
    this.storefront,
    required this.homeFolder,
    required this.addedAt,
  });

  String get displayName => name ?? email ?? id;
  String get regionLabel => storefront ?? '—';

  static String safeFolderName(String value) {
    final buffer = StringBuffer();
    for (final codeUnit in value.toLowerCase().codeUnits) {
      final ch = String.fromCharCode(codeUnit);
      if ((codeUnit >= 97 && codeUnit <= 122) ||
          (codeUnit >= 48 && codeUnit <= 57) ||
          ch == '.' ||
          ch == '_' ||
          ch == '-') {
        buffer.write(ch);
      } else {
        buffer.write('_');
      }
    }
    final result = buffer.toString();
    return result.isEmpty ? 'account' : result;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'name': name,
        'storefront': storefront,
        'homeFolder': homeFolder,
        'addedAt': addedAt.toIso8601String(),
      };

  factory AccountProfile.fromJson(Map<String, dynamic> json) {
    return AccountProfile(
      id: json['id'] as String,
      email: json['email'] as String?,
      name: json['name'] as String?,
      storefront: json['storefront'] as String?,
      homeFolder: (json['homeFolder'] as String?) ??
          safeFolderName(json['id'] as String),
      addedAt: DateTime.tryParse((json['addedAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  static List<AccountProfile> decodeList(String raw) {
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(AccountProfile.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static String encodeList(List<AccountProfile> list) =>
      jsonEncode(list.map((p) => p.toJson()).toList());
}
