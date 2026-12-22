import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';
import '../domain/auth_user.dart';

class AuthRepository {
  AuthRepository(this._apiClient, this._tokenStorage);

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  Future<AuthUser> login({
    required String username,
    required String password,
  }) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>(
      '/login',
      data: {'username': username, 'password': password},
    );

    final responseData = response.data;

    if (responseData == null ||
        responseData['token'] is! String ||
        responseData['user'] is! Map) {
      throw const FormatException('ログインレスポンスの形式が不正です');
    }

    final token = responseData['token'] as String;

    final userJson = Map<String, dynamic>.from(responseData['user'] as Map);

    final user = AuthUser.fromJson(userJson);

    await _tokenStorage.saveToken(token);

    return user;
  }

  Future<void> logout() async {
    await _tokenStorage.deleteToken();
  }

  // 保存済みJWTを利用して現在のユーザーを取得
  Future<AuthUser> fetchCurrentUser() async {
    final response = await _apiClient.dio.get<Map<String, dynamic>>('/me');

    final responseData = response.data;

    if (responseData == null ||
        responseData['id'] is! num ||
        responseData['username'] is! String) {
      throw const FormatException('ユーザー情報のレスポンス形式が不正です');
    }

    return AuthUser.fromJson(responseData);
  }
}
