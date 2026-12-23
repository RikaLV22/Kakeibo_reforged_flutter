import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/personal_account.dart';
import '../../data/personal_account_operation.dart';
import '../../data/personal_bank.dart';
import '../providers/personal_calendar_provider.dart';
import '../widgets/personal_account_balance_dialog.dart';
import '../widgets/personal_account_edit_dialog.dart';
import '../widgets/personal_account_transfer_dialog.dart';

class PersonalAccountDetailPage extends ConsumerWidget {
  const PersonalAccountDetailPage({super.key, required this.accountId});

  final int accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountAsync = ref.watch(personalAccountDetailProvider(accountId));

    final operationsAsync = ref.watch(
      personalAccountOperationsProvider(accountId),
    );

    Future<void> refresh() async {
      ref.invalidate(personalAccountDetailProvider(accountId));
      ref.invalidate(personalAccountOperationsProvider(accountId));

      try {
        await ref.read(personalAccountDetailProvider(accountId).future);
        await ref.read(personalAccountOperationsProvider(accountId).future);
      } catch (_) {
        // エラー表示はAsyncValue側で処理する。
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(title: const Text('口座詳細')),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: accountAsync.when(
          data: (account) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                // 口座概要
                _AccountOverviewCard(
                  account: account,
                  onEdit: () {
                    _openAccountEditDialog(
                      context: context,
                      ref: ref,
                      account: account,
                    );
                  },
                  onDelete: () {
                    _openDeleteAccountDialog(
                      context: context,
                      ref: ref,
                      account: account,
                    );
                  },
                  onDeposit: () {
                    _openBalanceDialog(
                      context: context,
                      ref: ref,
                      account: account,
                      isDeposit: true,
                    );
                  },
                  onWithdraw: () {
                    _openBalanceDialog(
                      context: context,
                      ref: ref,
                      account: account,
                      isDeposit: false,
                    );
                  },
                  onTransfer: () {
                    _openTransferDialog(
                      context: context,
                      ref: ref,
                      sourceAccount: account,
                    );
                  },
                ),

                const SizedBox(height: 16),

                // 口座操作履歴
                _AccountOperationsCard(
                  accountId: accountId,
                  operationsAsync: operationsAsync,
                  onRetry: () {
                    ref.invalidate(
                      personalAccountOperationsProvider(accountId),
                    );
                  },
                ),

                const SizedBox(height: 16),

                // 通常の収入・支出履歴
                _AccountHistoryCard(account: account),
              ],
            );
          },
          loading: () {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(
                  height: 300,
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
            );
          },
          error: (error, stackTrace) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 80),
                const Icon(
                  Icons.error_outline,
                  size: 48,
                  color: Color(0xFFE56557),
                ),
                const SizedBox(height: 16),
                const Text(
                  '口座情報を取得できませんでした。',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  error.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 16),
                Center(
                  child: FilledButton.icon(
                    onPressed: refresh,
                    icon: const Icon(Icons.refresh),
                    label: const Text('再読み込み'),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ============================================================
// 口座編集ダイアログ
// ============================================================

Future<void> _openAccountEditDialog({
  required BuildContext context,
  required WidgetRef ref,
  required PersonalAccount account,
}) async {
  // 銀行一覧を取得
  final banks = await _fetchBanksForEdit(
    context: context,
    ref: ref,
  );

  if (!context.mounted || banks == null) return;

  final actions = ref.read(personalAccountActionsProvider);

  final updated = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return PersonalAccountEditDialog(
        account: account,
        banks: banks,
        onSave: (data) async {
          await actions.updateAccount(
            accountId: account.id,
            bankId: data.bankId,
            accountNumber: data.accountNumber,
          );
        },
      );
    },
  );

  if (!context.mounted || updated != true) return;

  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('口座情報を更新しました。'),
    ),
  );
}

/// 編集用の銀行一覧を取得
Future<List<PersonalBank>?> _fetchBanksForEdit({
  required BuildContext context,
  required WidgetRef ref,
}) async {
  try {
    return await ref.read(personalBanksProvider.future);
  } catch (error) {
    if (!context.mounted) return null;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('銀行一覧を取得できませんでした。\n$error'),
      ),
    );

    return null;
  }
}

// ============================================================
// 口座削除確認ダイアログ
// ============================================================

Future<void> _openDeleteAccountDialog({
  required BuildContext context,
  required WidgetRef ref,
  required PersonalAccount account,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text(
          '口座を削除しますか？',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          '${account.bankName}\n'
          '口座番号：${account.accountNumber}\n\n'
          'この口座を削除します。\n'
          '残高が0円で、取引履歴・残高操作履歴がない場合のみ削除できます。',
          style: const TextStyle(
            fontSize: 14,
            height: 1.6,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(false);
            },
            child: const Text('キャンセル'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE56557),
            ),
            onPressed: () {
              Navigator.of(dialogContext).pop(true);
            },
            icon: const Icon(Icons.delete_outline),
            label: const Text('削除する'),
          ),
        ],
      );
    },
  );

  if (!context.mounted || confirmed != true) return;

  try {
    // Provider経由で削除
    await ref
        .read(personalAccountActionsProvider)
        .deleteAccount(account.id);

    if (!context.mounted) return;

    // 詳細画面を閉じる前にMessengerを取得
    final messenger = ScaffoldMessenger.of(context);

    // 口座詳細画面を閉じてダッシュボードへ戻る
    Navigator.of(context).pop(true);

    messenger.showSnackBar(
      const SnackBar(
        content: Text('口座を削除しました。'),
      ),
    );
  } catch (error) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _accountDeleteErrorMessage(error),
        ),
      ),
    );
  }
}

/// 削除APIのエラー内容を取得
String _accountDeleteErrorMessage(Object error) {
  if (error is DioException) {
    final responseData = error.response?.data;

    if (responseData is Map) {
      // 複数のエラーがある場合
      final errors = responseData['errors'];

      if (errors is List && errors.isNotEmpty) {
        return errors.join('\n');
      }

      // 単一エラーの場合
      final message = responseData['error'];

      if (message is String && message.isNotEmpty) {
        return message;
      }
    }
  }

  return '口座を削除できませんでした。\n$error';
}

// ============================================================
// 残高調整ダイアログ
// ============================================================

Future<void> _openBalanceDialog({
  required BuildContext context,
  required WidgetRef ref,
  required PersonalAccount account,
  required bool isDeposit,
}) async {
  final repository = ref.read(personalCalendarRepositoryProvider);

  final updated = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return PersonalAccountBalanceDialog(
        isDeposit: isDeposit,
        onSave: (amount) async {
          if (isDeposit) {
            await repository.addAccountBalance(
              accountId: account.id,
              amount: amount,
            );
          } else {
            await repository.subtractAccountBalance(
              accountId: account.id,
              amount: amount,
            );
          }
        },
      );
    },
  );

  if (!context.mounted || updated != true) return;

  // 残高と操作履歴を再取得
  ref.invalidate(personalAccountDetailProvider(account.id));
  ref.invalidate(personalAccountOperationsProvider(account.id));
  ref.invalidate(personalAccountsProvider);

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        isDeposit ? '残高を加算しました。' : '残高を減算しました。',
      ),
    ),
  );
}

// ============================================================
// 口座間振替ダイアログ
// ============================================================

Future<void> _openTransferDialog({
  required BuildContext context,
  required WidgetRef ref,
  required PersonalAccount sourceAccount,
}) async {
  List<PersonalAccount> accounts;

  // 振替先を含む口座一覧を取得
  try {
    accounts = await ref.read(personalAccountsProvider.future);
  } catch (error) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('口座一覧を取得できませんでした。\n$error'),
      ),
    );

    return;
  }

  if (!context.mounted) return;

  final repository = ref.read(personalCalendarRepositoryProvider);

  final transferred = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return PersonalAccountTransferDialog(
        sourceAccount: sourceAccount,
        accounts: accounts,
        onSave: (toAccountId, amount) async {
          await repository.transferAccounts(
            fromAccountId: sourceAccount.id,
            toAccountId: toAccountId,
            amount: amount,
          );
        },
      );
    },
  );

  if (!context.mounted || transferred != true) return;

  // 振替後の残高・操作履歴を再取得
  ref.invalidate(personalAccountDetailProvider(sourceAccount.id));
  ref.invalidate(personalAccountOperationsProvider(sourceAccount.id));
  ref.invalidate(personalAccountsProvider);

  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('口座間振替が完了しました。'),
    ),
  );
}

// ============================================================
// 口座概要カード
// ============================================================

class _AccountOverviewCard extends StatelessWidget {
  const _AccountOverviewCard({
    required this.account,
    required this.onEdit,
    required this.onDelete,
    required this.onDeposit,
    required this.onWithdraw,
    required this.onTransfer,
  });

  final PersonalAccount account;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onDeposit;
  final VoidCallback onWithdraw;
  final VoidCallback onTransfer;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE9EDF5)),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D141E37),
            blurRadius: 20,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5FA),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.account_balance,
                  color: Color(0xFF20A8CA),
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.bankName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF293241),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '口座番号：${account.accountNumber}',
                      style: const TextStyle(
                        color: Color(0xFF8A94A6),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // 口座情報編集
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF20A8CA),
                side: const BorderSide(
                  color: Color(0xFF20A8CA),
                ),
                padding: const EdgeInsets.symmetric(vertical: 11),
              ),
              onPressed: onEdit,
              icon: const Icon(
                Icons.edit_outlined,
                size: 18,
              ),
              label: const Text('口座情報を編集'),
            ),
          ),

          const SizedBox(height: 8),

          // 口座削除
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFE56557),
                side: const BorderSide(
                  color: Color(0xFFE56557),
                ),
                padding: const EdgeInsets.symmetric(vertical: 11),
              ),
              onPressed: onDelete,
              icon: const Icon(
                Icons.delete_outline,
                size: 18,
              ),
              label: const Text('口座を削除'),
            ),
          ),

          const SizedBox(height: 18),

          const Text(
            '現在の残高',
            style: TextStyle(
              color: Color(0xFF8A94A6),
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            '¥${_formatYen(account.balance)}',
            style: const TextStyle(
              color: Color(0xFF1F2937),
              fontSize: 30,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.7,
            ),
          ),

          const SizedBox(height: 20),

          // 残高加算・減算
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF31B985),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: onDeposit,
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text('残高を加算'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFE56557),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: onWithdraw,
                  icon: const Icon(Icons.remove_circle_outline),
                  label: const Text('残高を減算'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // 口座間振替
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF20A8CA),
                side: const BorderSide(color: Color(0xFF20A8CA)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: onTransfer,
              icon: const Icon(Icons.swap_horiz),
              label: const Text('口座間振替'),
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            '※ 残高調整・口座間振替は通常の収支取引履歴とは別に記録されます。',
            style: TextStyle(
              color: Color(0xFF9AA3B1),
              fontSize: 10,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 12),

          const Divider(color: Color(0xFFE9EDF5)),

          const SizedBox(height: 10),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '登録済みの取引',
                style: TextStyle(
                  color: Color(0xFF8A94A6),
                  fontSize: 12,
                ),
              ),
              Text(
                '${account.transactionCount}件',
                style: const TextStyle(
                  color: Color(0xFF293241),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),

          if (account.registeredAt != null) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '登録日',
                  style: TextStyle(
                    color: Color(0xFF8A94A6),
                    fontSize: 12,
                  ),
                ),
                Text(
                  _formatDate(account.registeredAt!),
                  style: const TextStyle(
                    color: Color(0xFF293241),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// 口座操作履歴
// ============================================================

class _AccountOperationsCard extends StatelessWidget {
  const _AccountOperationsCard({
    required this.accountId,
    required this.operationsAsync,
    required this.onRetry,
  });

  final int accountId;
  final AsyncValue<List<PersonalAccountOperation>> operationsAsync;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE9EDF5)),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D141E37),
            blurRadius: 20,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '口座操作履歴',
            style: TextStyle(
              color: Color(0xFF1F2937),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '残高調整・口座間振替の履歴（最大50件）',
            style: TextStyle(
              color: Color(0xFF8A94A6),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 16),

          operationsAsync.when(
            data: (operations) {
              if (operations.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.history,
                          size: 40,
                          color: Color(0xFFB8C1CF),
                        ),
                        SizedBox(height: 10),
                        Text(
                          '口座操作履歴はありません。',
                          style: TextStyle(
                            color: Color(0xFF8A94A6),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  for (var i = 0; i < operations.length; i++) ...[
                    _AccountOperationTile(
                      accountId: accountId,
                      operation: operations[i],
                    ),
                    if (i != operations.length - 1)
                      const Divider(
                        height: 24,
                        color: Color(0xFFE9EDF5),
                      ),
                  ],
                ],
              );
            },
            loading: () {
              return const SizedBox(
                height: 120,
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              );
            },
            error: (error, stackTrace) {
              return Column(
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Color(0xFFE56557),
                    size: 36,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '操作履歴を取得できませんでした。',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    error.toString(),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF8A94A6),
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('再読み込み'),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 操作履歴の行
// ============================================================

class _AccountOperationTile extends StatelessWidget {
  const _AccountOperationTile({
    required this.accountId,
    required this.operation,
  });

  final int accountId;
  final PersonalAccountOperation operation;

  @override
  Widget build(BuildContext context) {
    final isPositive = operation.isPositiveForAccount(accountId);

    final accentColor = isPositive
        ? const Color(0xFF31B985)
        : const Color(0xFFE56557);

    final backgroundColor = isPositive
        ? const Color(0xFFEAF8F1)
        : const Color(0xFFFFEEEE);

    final counterpart = operation.counterpartNameForAccount(accountId);

    final balanceBefore = operation.balanceBeforeForAccount(accountId);

    final balanceAfter = operation.balanceAfterForAccount(accountId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                operation.isTransfer
                    ? Icons.swap_horiz
                    : isPositive
                        ? Icons.add_circle_outline
                        : Icons.remove_circle_outline,
                color: accentColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    operation.titleForAccount(accountId),
                    style: const TextStyle(
                      color: Color(0xFF293241),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatDateTime(operation.createdAt),
                    style: const TextStyle(
                      color: Color(0xFF9AA3B1),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${isPositive ? '+' : '-'}¥${_formatYen(operation.amount)}',
              style: TextStyle(
                color: accentColor,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),

        if (counterpart != null) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.account_balance_outlined,
                size: 14,
                color: Color(0xFF8A94A6),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '振替相手：$counterpart',
                  style: const TextStyle(
                    color: Color(0xFF8A94A6),
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ],

        if (balanceBefore != null && balanceAfter != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 9,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '変更前',
                        style: TextStyle(
                          color: Color(0xFF9AA3B1),
                          fontSize: 9,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '¥${_formatYen(balanceBefore)}',
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward,
                  size: 16,
                  color: Color(0xFF9AA3B1),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        '変更後',
                        style: TextStyle(
                          color: Color(0xFF9AA3B1),
                          fontSize: 9,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '¥${_formatYen(balanceAfter)}',
                        style: const TextStyle(
                          color: Color(0xFF293241),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ============================================================
// 通常の収入・支出取引履歴
// ============================================================

class _AccountHistoryCard extends StatelessWidget {
  const _AccountHistoryCard({required this.account});

  final PersonalAccount account;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE9EDF5)),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D141E37),
            blurRadius: 20,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '最近の取引',
            style: TextStyle(
              color: Color(0xFF1F2937),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '通常の収入・支出取引履歴（最大10件）',
            style: TextStyle(
              color: Color(0xFF8A94A6),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 16),

          if (account.transactions.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 30),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 40,
                      color: Color(0xFFB8C1CF),
                    ),
                    SizedBox(height: 10),
                    Text(
                      '取引履歴はありません。',
                      style: TextStyle(
                        color: Color(0xFF8A94A6),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            for (var i = 0; i < account.transactions.length; i++) ...[
              _AccountTransactionTile(
                transaction: account.transactions[i],
              ),
              if (i != account.transactions.length - 1)
                const Divider(
                  height: 20,
                  color: Color(0xFFE9EDF5),
                ),
            ],
        ],
      ),
    );
  }
}

// ============================================================
// 通常の取引履歴の行
// ============================================================

class _AccountTransactionTile extends StatelessWidget {
  const _AccountTransactionTile({required this.transaction});

  final PersonalAccountTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.isIncome;

    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: isIncome
                ? const Color(0xFFEAF8F1)
                : const Color(0xFFFFEEEE),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            isIncome ? Icons.south_west : Icons.north_east,
            color: isIncome
                ? const Color(0xFF31B985)
                : const Color(0xFFE56557),
            size: 19,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                transaction.category ?? (isIncome ? '収入' : '支出'),
                style: const TextStyle(
                  color: Color(0xFF293241),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _formatDate(transaction.date),
                style: const TextStyle(
                  color: Color(0xFF9AA3B1),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
        Text(
          '${isIncome ? '+' : '-'}¥${_formatYen(transaction.amount)}',
          style: TextStyle(
            color: isIncome
                ? const Color(0xFF31B985)
                : const Color(0xFFE56557),
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// 表示用フォーマット
// ============================================================

String _formatYen(num value) {
  final digits = value.abs().round().toString();
  final buffer = StringBuffer();

  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write(',');
    }

    buffer.write(digits[i]);
  }

  return '${value < 0 ? '-' : ''}$buffer';
}

String _formatDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');

  return '$year/$month/$day';
}

String _formatDateTime(DateTime date) {
  final dateText = _formatDate(date);
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');

  return '$dateText $hour:$minute';
}
