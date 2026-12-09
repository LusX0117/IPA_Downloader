class AccountInfo {
  final String? email;
  final String? name;
  final String? storefront;
  final bool success;

  const AccountInfo({
    this.email,
    this.name,
    this.storefront,
    required this.success,
  });

  String get displayName => name ?? email ?? '已登录';

  factory AccountInfo.fromJson(Map<String, dynamic> json) {
    return AccountInfo(
      email: json['email'] as String?,
      name: json['name'] as String?,
      storefront: json['storefront'] as String?,
      success: (json['success'] as bool?) ?? false,
    );
  }
}

class IpatoolErrorResponse {
  final bool? success;
  final String? error;

  const IpatoolErrorResponse({this.success, this.error});

  factory IpatoolErrorResponse.fromJson(Map<String, dynamic> json) {
    return IpatoolErrorResponse(
      success: json['success'] as bool?,
      error: json['error'] as String?,
    );
  }
}
