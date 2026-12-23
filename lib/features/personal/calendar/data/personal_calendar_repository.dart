import '../../../../core/network/api_client.dart';
import 'personal_account.dart';
import 'personal_account_operation.dart';
import 'personal_bank.dart';
import 'personal_transaction.dart';

class PersonalCalendarRepository {
  PersonalCalendarRepository(this._apiClient);

  final ApiClient _apiClient;

  /// 個人取引一覧を取得
  ///
  /// GET /personal_transactions
  Future<List<PersonalTransaction>> fetchTransactions() async {
    final response = await _apiClient.dio.get<dynamic>(
      '/personal_transactions',
    );

    return _parseList(response.data, '個人取引', PersonalTransaction.fromJson);
  }

  /// 銀行一覧を取得
  ///
  /// GET /banks
  Future<List<PersonalBank>> fetchBanks() async {
    final response = await _apiClient.dio.get<dynamic>('/banks');

    return _parseList(response.data, '銀行一覧', PersonalBank.fromJson);
  }

  /// 個人口座一覧を取得
  ///
  /// GET /personal_accounts
  Future<List<PersonalAccount>> fetchAccounts() async {
    final response = await _apiClient.dio.get<dynamic>('/personal_accounts');

    return _parseList(response.data, '個人口座', PersonalAccount.fromJson);
  }

  /// 個人口座詳細を取得
  ///
  /// GET /personal_accounts/:id
  Future<PersonalAccount> fetchAccount(int id) async {
    final response = await _apiClient.dio.get<dynamic>(
      '/personal_accounts/$id',
    );

    return _parseObject(response.data, '口座詳細', PersonalAccount.fromJson);
  }

  /// 個人口座の操作履歴を取得
  ///
  /// GET /personal_accounts/:id/operations
  Future<List<PersonalAccountOperation>> fetchAccountOperations(
    int accountId,
  ) async {
    final response = await _apiClient.dio.get<dynamic>(
      '/personal_accounts/$accountId/operations',
    );

    return _parseList(
      response.data,
      '口座操作履歴',
      PersonalAccountOperation.fromJson,
    );
  }

  /// 個人口座を新規登録
  ///
  /// POST /personal_accounts
  Future<void> createAccount({
    required int bankId,
    required String accountNumber,
    required int balance,
  }) async {
    await _apiClient.dio.post<dynamic>(
      '/personal_accounts',
      data: {
        'account': {
          'bank_id': bankId,
          'account_number': accountNumber,
          'balance': balance,
        },
      },
    );
  }

  /// 個人口座情報を更新
  ///
  /// PATCH /personal_accounts/:id
  ///
  /// 銀行と口座番号のみ変更する。
  /// 残高はこのAPIでは変更しない。
  Future<PersonalAccount> updateAccount({
    required int accountId,
    required int bankId,
    required String accountNumber,
  }) async {
    final response = await _apiClient.dio.patch<dynamic>(
      '/personal_accounts/$accountId',
      data: {
        'account': {
          'bank_id': bankId,
          'account_number': accountNumber,
        },
      },
    );

    return _parseObject(
      response.data,
      '口座更新',
      PersonalAccount.fromJson,
    );
  }

  /// 個人口座を削除
  ///
  /// DELETE /personal_accounts/:id
  ///
  /// 取引履歴・残高操作履歴がある場合や、
  /// 残高が0円ではない場合はAPI側で削除が拒否される。
  Future<void> deleteAccount(int accountId) async {
    await _apiClient.dio.delete<dynamic>(
      '/personal_accounts/$accountId',
    );
  }

  /// 口座残高を加算
  ///
  /// PATCH /personal_accounts/:id/add_balance
  Future<PersonalAccount> addAccountBalance({
    required int accountId,
    required int amount,
  }) async {
    final response = await _apiClient.dio.patch<dynamic>(
      '/personal_accounts/$accountId/add_balance',
      data: {'amount': amount},
    );

    return _parseObject(response.data, '残高加算', PersonalAccount.fromJson);
  }

  /// 口座残高を減算
  ///
  /// PATCH /personal_accounts/:id/subtract_balance
  Future<PersonalAccount> subtractAccountBalance({
    required int accountId,
    required int amount,
  }) async {
    final response = await _apiClient.dio.patch<dynamic>(
      '/personal_accounts/$accountId/subtract_balance',
      data: {'amount': amount},
    );

    return _parseObject(response.data, '残高減算', PersonalAccount.fromJson);
  }

  /// 口座間で資金を振り替える
  ///
  /// POST /personal_accounts/transfer
  Future<void> transferAccounts({
    required int fromAccountId,
    required int toAccountId,
    required int amount,
  }) async {
    await _apiClient.dio.post<dynamic>(
      '/personal_accounts/transfer',
      data: {
        'from_account_id': fromAccountId,
        'to_account_id': toAccountId,
        'amount': amount,
      },
    );
  }

  /// 個人取引を新規登録
  ///
  /// POST /personal_transactions
  Future<void> createTransaction({
    required String transactionType,
    required String category,
    required int amount,
    required DateTime date,
    required String paymentMethod,
    required int? accountId,
  }) async {
    await _apiClient.dio.post<dynamic>(
      '/personal_transactions',
      data: _buildTransactionPayload(
        transactionType: transactionType,
        category: category,
        amount: amount,
        date: date,
        paymentMethod: paymentMethod,
        accountId: accountId,
      ),
    );
  }

  /// 個人取引を更新
  ///
  /// PATCH /personal_transactions/:id
  Future<void> updateTransaction({
    required int id,
    required String transactionType,
    required String category,
    required int amount,
    required DateTime date,
    required String paymentMethod,
    required int? accountId,
  }) async {
    await _apiClient.dio.patch<dynamic>(
      '/personal_transactions/$id',
      data: _buildTransactionPayload(
        transactionType: transactionType,
        category: category,
        amount: amount,
        date: date,
        paymentMethod: paymentMethod,
        accountId: accountId,
      ),
    );
  }

  /// 個人取引を削除
  ///
  /// DELETE /personal_transactions/:id
  Future<void> deleteTransaction(int id) async {
    await _apiClient.dio.delete<dynamic>('/personal_transactions/$id');
  }

  /// 取引登録・更新用のリクエストデータを生成
  Map<String, dynamic> _buildTransactionPayload({
    required String transactionType,
    required String category,
    required int amount,
    required DateTime date,
    required String paymentMethod,
    required int? accountId,
  }) {
    return {
      'transaction': {
        'transaction_type': transactionType,
        'category': category,
        'amount': amount,
        'date': _formatDate(date),
        'payment_method': paymentMethod,
        'account_id': accountId,
      },
    };
  }

  /// 日付をYYYY-MM-DD形式に変換
  String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  /// APIレスポンスのオブジェクトをモデルに変換
  T _parseObject<T>(
    dynamic data,
    String resourceName,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (data is! Map) {
      throw FormatException('$resourceName APIのレスポンス形式が正しくありません。');
    }

    return fromJson(Map<String, dynamic>.from(data));
  }

  /// APIレスポンスの配列をモデルのリストに変換
  List<T> _parseList<T>(
    dynamic data,
    String resourceName,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (data is! List) {
      throw FormatException('$resourceName APIのレスポンス形式が正しくありません。');
    }

    return data
        .map<T>((item) {
          if (item is! Map) {
            throw FormatException('$resourceName のデータ形式が正しくありません。');
          }

          return fromJson(Map<String, dynamic>.from(item));
        })
        .toList(growable: false);
  }
}
