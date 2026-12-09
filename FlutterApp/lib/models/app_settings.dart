import 'dart:convert';

class AppSettings {
  String outputDirectory;
  bool includeAppId;
  bool includeMinIos;
  bool includeAccount;

  AppSettings({
    required this.outputDirectory,
    this.includeAppId = false,
    this.includeMinIos = true,
    this.includeAccount = true,
  });

  AppSettings copyWith({
    String? outputDirectory,
    bool? includeAppId,
    bool? includeMinIos,
    bool? includeAccount,
  }) {
    return AppSettings(
      outputDirectory: outputDirectory ?? this.outputDirectory,
      includeAppId: includeAppId ?? this.includeAppId,
      includeMinIos: includeMinIos ?? this.includeMinIos,
      includeAccount: includeAccount ?? this.includeAccount,
    );
  }

  Map<String, dynamic> toJson() => {
        'outputDirectory': outputDirectory,
        'includeAppID': includeAppId,
        'includeMinIOS': includeMinIos,
        'includeAccount': includeAccount,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      outputDirectory: (json['outputDirectory'] as String?) ?? '',
      includeAppId: (json['includeAppID'] as bool?) ?? false,
      includeMinIos: (json['includeMinIOS'] as bool?) ?? true,
      includeAccount: (json['includeAccount'] as bool?) ?? true,
    );
  }

  String serialize() => jsonEncode(toJson());

  static AppSettings? deserialize(String raw) {
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return AppSettings.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }
}
