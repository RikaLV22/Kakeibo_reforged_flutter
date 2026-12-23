import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../auth/presentation/providers/auth_provider.dart';
import '../../data/personal_account.dart';
import '../../data/personal_account_operation.dart';
import '../../data/personal_bank.dart';
import '../../data/personal_calendar_repository.dart';
import '../../data/personal_transaction.dart';

/// 個人カレンダーのRepository
final personalCalendarRepositoryProvider = Provider<PersonalCalendarRepository>(
  (ref) {
    final apiClient = ref.watch(apiClientProvider);

    return PersonalCalendarRepository(apiClient);
  },
);

/// 個人取引一覧
final personalTransactionsProvider =
    FutureProvider.autoDispose<List<PersonalTransaction>>((ref) async {
      final repository = ref.watch(personalCalendarRepositoryProvider);

      return repository.fetchTransactions();
    });

/// 銀行一覧
final personalBanksProvider = FutureProvider.autoDispose<List<PersonalBank>>((
  ref,
) async {
  final repository = ref.watch(personalCalendarRepositoryProvider);

  return repository.fetchBanks();
});

/// 個人口座一覧
final personalAccountsProvider =
    FutureProvider.autoDispose<List<PersonalAccount>>((ref) async {
      final repository = ref.watch(personalCalendarRepositoryProvider);

      return repository.fetchAccounts();
    });

/// 個人口座詳細
final personalAccountDetailProvider = FutureProvider.autoDispose
    .family<PersonalAccount, int>((ref, accountId) async {
      final repository = ref.watch(personalCalendarRepositoryProvider);

      return repository.fetchAccount(accountId);
    });

/// 個人口座操作履歴
final personalAccountOperationsProvider = FutureProvider.autoDispose
    .family<List<PersonalAccountOperation>, int>((ref, accountId) async {
      final repository = ref.watch(personalCalendarRepositoryProvider);

      return repository.fetchAccountOperations(accountId);
    });

/// 個人口座の編集・削除操作
final personalAccountActionsProvider = Provider<PersonalAccountActions>((
  ref,
) {
  final repository = ref.watch(personalCalendarRepositoryProvider);

  return PersonalAccountActions(
    repository,
    () {
      ref.invalidate(personalAccountsProvider);
    },
    (accountId) {
      ref.invalidate(personalAccountDetailProvider(accountId));
    },
    (accountId) {
      ref.invalidate(personalAccountOperationsProvider(accountId));
    },
  );
});

/// 個人口座の編集・削除処理
class PersonalAccountActions {
  PersonalAccountActions(
    this._repository,
    this._invalidateAccountList,
    this._invalidateAccountDetail,
    this._invalidateAccountOperations,
  );

  final PersonalCalendarRepository _repository;

  final void Function() _invalidateAccountList;
  final void Function(int accountId) _invalidateAccountDetail;
  final void Function(int accountId) _invalidateAccountOperations;

  /// 個人口座情報を更新
  Future<PersonalAccount> updateAccount({
    required int accountId,
    required int bankId,
    required String accountNumber,
  }) async {
    final updatedAccount = await _repository.updateAccount(
      accountId: accountId,
      bankId: bankId,
      accountNumber: accountNumber,
    );

    _invalidateAccountList();
    _invalidateAccountDetail(accountId);

    return updatedAccount;
  }

  /// 個人口座を削除
  Future<void> deleteAccount(int accountId) async {
    await _repository.deleteAccount(accountId);

    _invalidateAccountList();
    _invalidateAccountDetail(accountId);
    _invalidateAccountOperations(accountId);
  }
}
