import 'dart:io';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

class PlatformHelper {
  const PlatformHelper();

  /// Windows 没有 AirDrop/系统分享面板，界面改用本地文件操作。
  bool get supportsShareSheet => Platform.isMacOS;

  Future<void> openDirectory(String path) async {
    final directory = Directory(path);
    if (!directory.existsSync()) {
      await directory.create(recursive: true);
    }
    if (Platform.isMacOS) {
      await Process.run('open', [path]);
    } else if (Platform.isWindows) {
      await Process.run('explorer', [path]);
    }
  }

  Future<void> revealFile(String path) async {
    if (Platform.isMacOS) {
      await Process.run('open', ['-R', path]);
    } else if (Platform.isWindows) {
      // explorer 的 /select, 必须与路径在同一个参数里，否则定位不到文件。
      await Process.run('explorer', ['/select,$path']);
    }
  }

  Future<void> openFile(String path) async {
    if (Platform.isMacOS) {
      await Process.run('open', [path]);
    } else if (Platform.isWindows) {
      await Process.run('explorer', [path]);
    }
  }

  Future<void> copyPath(String path) async {
    await Clipboard.setData(ClipboardData(text: path));
  }

  Future<void> shareFile(String path) async {
    await Share.shareXFiles([XFile(path)]);
  }
}
