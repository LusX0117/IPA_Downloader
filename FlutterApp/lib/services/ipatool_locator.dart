import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class IpatoolLocator {
  static const environmentKey = 'IPATOOL_PATH';
  static const executableMac = 'ipatool-cpp-arm64';
  static const executableWindows = 'ipatool-cpp-1.3.7-windows-amd64.exe';

  static const macFiles = [
    executableMac,
    'libimobiledevice-1.0.6.dylib',
    'libplist-2.0.12.dylib',
  ];

  static const windowsFiles = [
    executableWindows,
    'libimobiledevice-1.0.dll',
    'libplist-2.0.dll',
  ];

  const IpatoolLocator();

  static String get executableName =>
      Platform.isWindows ? executableWindows : executableMac;

  Future<String?> prepare() async {
    final override = Platform.environment[environmentKey];
    if (override != null && override.isNotEmpty) {
      final file = File(override);
      return file.existsSync() ? file.absolute.path : null;
    }

    final platform = Platform.isWindows ? 'windows' : 'macos';
    final files = Platform.isWindows ? windowsFiles : macFiles;
    final support = await getApplicationSupportDirectory();
    final target = Directory('${support.path}${Platform.pathSeparator}engine');
    if (!target.existsSync()) {
      await target.create(recursive: true);
    }

    for (final name in files) {
      final destination = File('${target.path}${Platform.pathSeparator}$name');
      final data = await rootBundle.load('assets/engine/$platform/$name');
      final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      if (!destination.existsSync() ||
          destination.lengthSync() != bytes.length) {
        await destination.writeAsBytes(bytes, flush: true);
      }
      if (!Platform.isWindows) {
        await Process.run('chmod', ['+x', destination.path]);
      }
    }

    final executable = File(
      '${target.path}${Platform.pathSeparator}${executableName}',
    );
    return executable.existsSync() ? executable.absolute.path : null;
  }
}
