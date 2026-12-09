class VersionListResponse {
  final List<String> externalVersionIdentifiers;
  final bool? success;

  const VersionListResponse({
    required this.externalVersionIdentifiers,
    this.success,
  });

  factory VersionListResponse.fromJson(Map<String, dynamic> json) {
    final raw = json['externalVersionIdentifiers'];
    final ids = <String>[];
    if (raw is List) {
      for (final item in raw) {
        ids.add(item.toString());
      }
    }
    return VersionListResponse(
      externalVersionIdentifiers: ids,
      success: json['success'] as bool?,
    );
  }
}

class VersionOption {
  final String externalVersionId;
  final String displayVersion;
  final String releaseDate;
  final String minimumOsVersion;
  final List<String>? supportedPlatforms;

  const VersionOption({
    required this.externalVersionId,
    required this.displayVersion,
    required this.releaseDate,
    required this.minimumOsVersion,
    this.supportedPlatforms,
  });

  String get id => externalVersionId;

  factory VersionOption.fromJson(Map<String, dynamic> json) {
    final platforms = json['supportedPlatforms'];
    return VersionOption(
      externalVersionId: (json['externalVersionID'] as String?) ?? '',
      displayVersion: (json['displayVersion'] as String?) ?? '',
      releaseDate: (json['releaseDate'] as String?) ?? '',
      minimumOsVersion: (json['minimumOSVersion'] as String?) ?? 'NA',
      supportedPlatforms: platforms is List
          ? platforms.map((e) => e.toString()).toList()
          : null,
    );
  }

  static VersionOption placeholder(String externalVersionId) {
    return VersionOption(
      externalVersionId: externalVersionId,
      displayVersion: 'ID $externalVersionId',
      releaseDate: '',
      minimumOsVersion: 'NA',
    );
  }
}
