import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const String _tokenKey = 'jwt_token';

  // JWTを保存
  Future<void> saveToken(String token) {
    return _storage.write(key: _tokenKey, value: token);
  }

  // JWTを取得
  Future<String?> readToken() {
    return _storage.read(key: _tokenKey);
  }

  // JWTを削除
  Future<void> deleteToken() {
    return _storage.delete(key: _tokenKey);
  }
}
