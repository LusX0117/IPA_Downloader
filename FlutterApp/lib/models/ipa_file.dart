import 'dart:io';

import '../services/formatting.dart';

class IpaFile {
  final String path;

  const IpaFile(this.path);

  String get name => File(path).uri.pathSegments.last;

  int get byteSize {
    try {
      return File(path).statSync().size;
    } catch (_) {
      return 0;
    }
  }

  String get sizeText => formatBytes(byteSize);

  String get dateText {
    try {
      return formatMediumDate(File(path).statSync().modified);
    } catch (_) {
      return '—';
    }
  }

  List<String> get _components {
    final base = name.toLowerCase().endsWith('.ipa')
        ? name.substring(0, name.length - 4)
        : name;
    return base.split('_');
  }

  int? get _platformIndex {
    final components = _components;
    for (var i = 0; i < components.length; i++) {
      if (components[i] == 'ios' || components[i] == 'ipados') return i;
    }
    return null;
  }

  String get versionText {
    final components = _components;
    final index = _platformIndex;
    if (index != null && index >= 2) return components[index - 1];
    return components.length > 1 ? components[1] : '—';
  }

  String get minIosText {
    final components = _components;
    final index = _platformIndex;
    if (index != null && index + 1 < components.length) {
      return components[index + 1].replaceAll('+', '');
    }
    return '—';
  }
}
