import 'package:flutter/services.dart';

import '../models/store_app.dart';

class AppCatalog {
  const AppCatalog();

  Future<List<StoreApp>> search(String term) async {
    String text;
    try {
      text = await rootBundle.loadString('assets/AppsList.txt');
    } catch (_) {
      return const [];
    }

    final needle = term.toLowerCase();
    final result = <StoreApp>[];
    for (final line in text.split('\n')) {
      final index = line.indexOf(':');
      if (index <= 0) continue;
      final name = line.substring(0, index).trim();
      final id = int.tryParse(line.substring(index + 1).trim());
      if (id == null || id < 100000) continue;
      if (!name.toLowerCase().contains(needle)) continue;
      result.add(
        StoreApp(
          appId: id,
          name: name,
          bundleId: '',
          version: StoreApp.placeholderVersion,
        ),
      );
    }
    return result;
  }
}
