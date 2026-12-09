import 'dart:convert';

/// 主题模式以字符串持久化，避免直接依赖 Flutter 的 ThemeMode 枚举。
enum AppThemeMode { system, light, dark }

extension AppThemeModeX on AppThemeMode {
  String get storageValue => switch (this) {
        AppThemeMode.system => 'system',
        AppThemeMode.light => 'light',
        AppThemeMode.dark => 'dark',
      };

  static AppThemeMode fromStorage(String value) => switch (value) {
        'light' => AppThemeMode.light,
        'dark' => AppThemeMode.dark,
        _ => AppThemeMode.system,
      };
}

class AppSettings {
  String outputDirectory;
  bool includeAppId;
  bool includeMinIos;
  bool includeAccount;
  AppThemeMode themeMode;

  AppSettings({
    required this.outputDirectory,
    this.includeAppId = false,
    this.includeMinIos = true,
    this.includeAccount = true,
    this.themeMode = AppThemeMode.system,
  });

  AppSettings copyWith({
    String? outputDirectory,
    bool? includeAppId,
    bool? includeMinIos,
    bool? includeAccount,
    AppThemeMode? themeMode,
  }) {
    return AppSettings(
      outputDirectory: outputDirectory ?? this.outputDirectory,
      includeAppId: includeAppId ?? this.includeAppId,
      includeMinIos: includeMinIos ?? this.includeMinIos,
      includeAccount: includeAccount ?? this.includeAccount,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  Map<String, dynamic> toJson() => {
        'outputDirectory': outputDirectory,
        'includeAppID': includeAppId,
        'includeMinIOS': includeMinIos,
        'includeAccount': includeAccount,
        'themeMode': themeMode.storageValue,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      outputDirectory: (json['outputDirectory'] as String?) ?? '',
      includeAppId: (json['includeAppID'] as bool?) ?? false,
      includeMinIos: (json['includeMinIOS'] as bool?) ?? true,
      includeAccount: (json['includeAccount'] as bool?) ?? true,
      themeMode: AppThemeModeX.fromStorage(
        (json['themeMode'] as String?) ?? 'system',
      ),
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
