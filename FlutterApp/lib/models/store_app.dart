class StoreApp {
  final int appId;
  final String name;
  final String bundleId;
  final String version;
  final double price;

  static const placeholderVersion = '—';

  const StoreApp({
    required this.appId,
    required this.name,
    required this.bundleId,
    required this.version,
    this.price = 0,
  });

  int get id => appId;

  String get resolvedVersionLabel =>
      version.isEmpty || version == placeholderVersion ? 'latest' : version;

  factory StoreApp.fromJson(Map<String, dynamic> json) {
    return StoreApp(
      appId: _toInt(json['id']) ?? 0,
      name: (json['name'] as String?) ?? '未命名应用',
      bundleId: (json['bundleId'] as String?) ?? '',
      version: (json['version'] as String?) ?? '',
      price: _toDouble(json['price']) ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': appId,
        'name': name,
        'bundleId': bundleId,
        'version': version,
        'price': price,
      };

  static int? extractAppId(String text) {
    final match = RegExp(r'id(\d{6,})').firstMatch(text);
    if (match != null) {
      return int.tryParse(match.group(1) ?? '');
    }
    if (RegExp(r'^\d+$').hasMatch(text)) {
      final value = int.tryParse(text);
      if (value != null && value >= 100000) return value;
    }
    return null;
  }

  static int? _toInt(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value);
    if (value is num) return value.toInt();
    return null;
  }

  static double? _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}

class SearchResponse {
  final List<StoreApp> apps;
  final int? count;

  const SearchResponse({required this.apps, this.count});

  factory SearchResponse.fromJson(Map<String, dynamic> json) {
    final rawApps = json['apps'];
    final apps = <StoreApp>[];
    if (rawApps is List) {
      for (final item in rawApps) {
        if (item is Map<String, dynamic>) apps.add(StoreApp.fromJson(item));
      }
    }
    return SearchResponse(
      apps: apps,
      count: rawApps is List ? rawApps.length : null,
    );
  }
}
