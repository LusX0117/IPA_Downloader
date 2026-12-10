import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/account_profile.dart';

/// 管理多个账号档案及其独立的 ipatool HOME 目录。
class AccountStore {
  static const _profilesKey = 'ipa.accounts';
  static const _activeKey = 'ipa.activeAccount';
  static const _passphrasePrefix = 'ipa.passphrase.';

  static FlutterSecureStorage get _secure => const FlutterSecureStorage();

  static Future<Directory> _homesRoot() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}${Platform.pathSeparator}Accounts${Platform.pathSeparator}homes');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<List<AccountProfile>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return AccountProfile.decodeList(prefs.getString(_profilesKey) ?? '[]');
  }

  static Future<void> save(List<AccountProfile> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profilesKey, AccountProfile.encodeList(list));
  }

  static Future<String?> loadActiveID() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_activeKey);
  }

  static Future<void> saveActiveID(String? id) async {
    final prefs = await SharedPreferences.getInstance();
    if (id == null) {
      await prefs.remove(_activeKey);
    } else {
      await prefs.setString(_activeKey, id);
    }
  }

  /// 账号独立 HOME 目录（ipatool 会在其中读写 .ipatool）。
  static Future<Directory> homeFor(AccountProfile profile) => homeForFolder(profile.homeFolder);

  static Future<Directory> homeForFolder(String folder) async {
    final root = await _homesRoot();
    final dir = Directory('${root.path}${Platform.pathSeparator}$folder');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// 新建账号时分配一个尚未占用的目录名。
  static Future<String> availableHomeFolder(String id) async {
    final base = AccountProfile.safeFolderName(id);
    final root = await _homesRoot();
    var candidate = base;
    var index = 2;
    while (await Directory('${root.path}${Platform.pathSeparator}$candidate').exists()) {
      candidate = '${base}_$index';
      index++;
    }
    return candidate;
  }

  /// 删除账号的独立 HOME 目录。
  static Future<void> removeHome(AccountProfile profile) async {
    final root = await _homesRoot();
    final dir = Directory('${root.path}${Platform.pathSeparator}${profile.homeFolder}');
    if (await dir.exists()) {
      try {
        await dir.delete(recursive: true);
      } catch (_) {}
    }
  }

  /// 把真实 HOME 的 .ipatool 复制到新账号目录（迁移旧账号，免重新登录）。
  static Future<void> copyLegacyState(AccountProfile profile) async {
    final legacy = Directory('${Platform.environment['HOME'] ?? Platform.environment['USERPROFILE']}${Platform.pathSeparator}.ipatool');
    if (!await legacy.exists()) return;
    final target = Directory('${(await homeFor(profile)).path}${Platform.pathSeparator}.ipatool');
    if (await target.exists()) {
      try {
        await target.delete(recursive: true);
      } catch (_) {}
    }
    try {
      await _copyDirectory(legacy, target);
    } catch (_) {}
  }

  /// 递归复制目录内容（Dart 标准库没有 Directory.copyRecursively）。
  static Future<void> _copyDirectory(Directory source, Directory target) async {
    if (!await target.exists()) await target.create(recursive: true);
    for (final entity in source.listSync(recursive: true, followLinks: false)) {
      // relative 自带前导分隔符（与 source.path 使用同一平台分隔符），直接拼接。
      final relative = entity.path.substring(source.path.length);
      final destPath = '${target.path}$relative';
      if (entity is Directory) {
        final dest = Directory(destPath);
        if (!await dest.exists()) await dest.create(recursive: true);
      } else if (entity is File) {
        final parent = File(destPath).parent;
        if (!await parent.exists()) await parent.create(recursive: true);
        await entity.copy(destPath);
      }
    }
  }

  static Future<void> savePassphrase(String id, String value) async {
    if (value.isEmpty) return;
    await _secure.write(key: '$_passphrasePrefix$id', value: value);
  }

  static Future<String?> loadPassphrase(String id) async {
    try {
      return await _secure.read(key: '$_passphrasePrefix$id');
    } catch (_) {
      return null;
    }
  }

  static Future<void> deletePassphrase(String id) async {
    try {
      await _secure.delete(key: '$_passphrasePrefix$id');
    } catch (_) {}
  }
}
