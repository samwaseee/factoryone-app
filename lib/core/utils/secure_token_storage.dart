import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureTokenStorage {
  const SecureTokenStorage({
    this._storage = const FlutterSecureStorage(),
  });

  static const tokenKey = 'access_token';

  final FlutterSecureStorage _storage;

  Future<String?> readToken() => _storage.read(key: tokenKey);

  Future<void> writeToken(String token) => _storage.write(
        key: tokenKey,
        value: token,
      );

  Future<void> clearToken() => _storage.delete(key: tokenKey);
}
