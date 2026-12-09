import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStore {
  static const key = 'keychainPassphrase';

  const SecureStore();

  FlutterSecureStorage get _storage => const FlutterSecureStorage();

  Future<String?> load() async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(String value) async {
    if (value.isEmpty) return;
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {
      // 凭据保存失败不应中断登录流程。
    }
  }

  Future<void> delete() async {
    try {
      await _storage.delete(key: key);
    } catch (_) {
      // 忽略删除失败。
    }
  }
}
