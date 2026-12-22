import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../auth/presentation/providers/auth_provider.dart';
import '../../data/personal_account.dart';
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
