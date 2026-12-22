import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/storage/token_storage.dart';
import '../../data/auth_repository.dart';
import '../../domain/auth_user.dart';

// JWTストレージ
final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return TokenStorage();
});

// Dio APIクライアント
final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(tokenStorage: ref.watch(tokenStorageProvider));
});

// 認証Repository
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(tokenStorageProvider),
  );
});

// 認証状態
final authControllerProvider = AsyncNotifierProvider<AuthController, AuthUser?>(
  AuthController.new,
);

class AuthController extends AsyncNotifier<AuthUser?> {
  late AuthRepository _repository;

  @override
  Future<AuthUser?> build() async {
    _repository = ref.watch(authRepositoryProvider);

    // 保存済みJWTを確認
    final token = await ref.read(tokenStorageProvider).readToken();

    if (token == null || token.isEmpty) {
      return null;
    }

    try {
      // JWTを使って現在のユーザーを取得
      return await _repository.fetchCurrentUser();
    } on DioException catch (error) {
      final statusCode = error.response?.statusCode;

      // 認証エラーの場合はJWTを削除
      if (statusCode == 401 || statusCode == 403) {
        await _repository.logout();
        return null;
      }

      // 通信障害やサーバーエラーはそのまま伝える
      rethrow;
    } on FormatException {
      // 不正なレスポンスの場合はJWTを削除
      await _repository.logout();
      return null;
    }
  }

  // ログイン
  Future<AuthUser> login({
    required String username,
    required String password,
  }) async {
    state = const AsyncLoading();

    try {
      final user = await _repository.login(
        username: username,
        password: password,
      );

      state = AsyncData(user);

      return user;
    } catch (error) {
      // ログインに失敗した場合は未認証状態に戻す
      state = const AsyncData(null);
      rethrow;
    }
  }

  // ログアウト
  Future<void> logout() async {
    await _repository.logout();

    state = const AsyncData(null);
  }
}
