import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists bearer tokens safely in OS secure storage (Keystore / Keychain / Web).
class GumboxTokenStorage {
  GumboxTokenStorage({required bool isVendor})
      : _key = isVendor ? 'gumbox_vendor_token' : 'gumbox_customer_token';

  static const _storage = FlutterSecureStorage();
  final String _key;

  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String token) async {
    try {
      await _storage.write(key: _key, value: token);
    } catch (_) {}
  }

  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } catch (_) {}
  }
}
