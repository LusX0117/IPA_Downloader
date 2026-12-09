import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:plist_parser/plist_parser.dart';

class IpaMetadata {
  final String minOs;
  final String platform;

  const IpaMetadata({required this.minOs, required this.platform});
}

class IpaReader {
  const IpaReader();

  IpaMetadata? read(String path) {
    try {
      final bytes = File(path).readAsBytesSync();
      final archive = ZipDecoder().decodeBytes(bytes);
      for (final file in archive.files) {
        if (!file.isFile || !_isInfoPlist(file.name)) continue;
        final content = file.content;
        if (content == null) continue;
        final map = PlistParser().parseBytes(Uint8List.fromList(content));
        final minOs = (map['MinimumOSVersion'] ?? 'NA').toString();
        var platform = 'iOS';
        final platformName = map['DTPlatformName'];
        final supported = map['CFBundleSupportedPlatforms'];
        if (platformName != null) {
          platform = _platformName(platformName.toString());
        } else if (supported is List && supported.isNotEmpty) {
          platform = _platformName(supported.first.toString());
        }
        return IpaMetadata(minOs: minOs, platform: platform);
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  bool _isInfoPlist(String name) {
    if (!name.startsWith('Payload/') || !name.endsWith('.app/Info.plist')) {
      return false;
    }
    final appSegment = name.substring(
      'Payload/'.length,
      name.length - '/Info.plist'.length,
    );
    return appSegment.endsWith('.app') && !appSegment.contains('/');
  }

  String _platformName(String raw) {
    final value = raw.toLowerCase();
    if (value.contains('iphoneos')) return 'iOS';
    if (value.contains('ipados')) return 'iPadOS';
    if (value.contains('tvos')) return 'tvOS';
    if (value.contains('watchos')) return 'watchOS';
    return raw;
  }
}
