class PersonalAccountOperation {
  const PersonalAccountOperation({
    required this.id,
    required this.operationType,
    required this.amount,
    required this.createdAt,
    this.account,
    this.balanceBefore,
    this.balanceAfter,
    this.fromAccount,
    this.fromBalanceBefore,
    this.fromBalanceAfter,
    this.toAccount,
    this.toBalanceBefore,
    this.toBalanceAfter,
  });

  final int id;
  final String operationType;
  final double amount;
  final DateTime createdAt;

  final PersonalAccountOperationAccount? account;
  final double? balanceBefore;
  final double? balanceAfter;

  final PersonalAccountOperationAccount? fromAccount;
  final double? fromBalanceBefore;
  final double? fromBalanceAfter;

  final PersonalAccountOperationAccount? toAccount;
  final double? toBalanceBefore;
  final double? toBalanceAfter;

  bool get isDeposit => operationType == 'deposit';

  bool get isWithdrawal => operationType == 'withdrawal';

  bool get isTransfer => operationType == 'transfer';

  /// 指定口座から見た操作名
  String titleForAccount(int accountId) {
    if (isDeposit) return '残高加算';
    if (isWithdrawal) return '残高減算';

    if (isTransfer) {
      if (fromAccount?.id == accountId) {
        return '口座間振替（出金）';
      }

      if (toAccount?.id == accountId) {
        return '口座間振替（入金）';
      }

      return '口座間振替';
    }

    return '不明な操作';
  }

  /// 指定口座から見た金額の符号
  bool isPositiveForAccount(int accountId) {
    if (isDeposit) return true;
    if (isWithdrawal) return false;

    if (isTransfer) {
      return toAccount?.id == accountId;
    }

    return false;
  }

  /// 振替相手の口座名
  String? counterpartNameForAccount(int accountId) {
    if (!isTransfer) return null;

    if (fromAccount?.id == accountId) {
      return toAccount?.displayName;
    }

    if (toAccount?.id == accountId) {
      return fromAccount?.displayName;
    }

    return null;
  }

  /// 指定口座の操作前残高
  double? balanceBeforeForAccount(int accountId) {
    if (isTransfer) {
      if (fromAccount?.id == accountId) {
        return fromBalanceBefore;
      }

      if (toAccount?.id == accountId) {
        return toBalanceBefore;
      }

      return null;
    }

    if (account?.id == accountId) {
      return balanceBefore;
    }

    return null;
  }

  /// 指定口座の操作後残高
  double? balanceAfterForAccount(int accountId) {
    if (isTransfer) {
      if (fromAccount?.id == accountId) {
        return fromBalanceAfter;
      }

      if (toAccount?.id == accountId) {
        return toBalanceAfter;
      }

      return null;
    }

    if (account?.id == accountId) {
      return balanceAfter;
    }

    return null;
  }

  factory PersonalAccountOperation.fromJson(Map<String, dynamic> json) {
    final rawDate = json['created_at']?.toString();
    final createdAt = DateTime.tryParse(rawDate ?? '');

    if (createdAt == null) {
      throw FormatException('口座操作履歴の日付を読み取れません: $rawDate');
    }

    return PersonalAccountOperation(
      id: _operationToInt(json['id']) ?? 0,
      operationType: json['operation_type']?.toString() ?? '',
      amount: _operationToDouble(json['amount']),
      createdAt: createdAt,

      account: _parseOperationAccount(json['account']),
      balanceBefore: _operationToNullableDouble(json['balance_before']),
      balanceAfter: _operationToNullableDouble(json['balance_after']),

      fromAccount: _parseOperationAccount(json['from_account']),
      fromBalanceBefore: _operationToNullableDouble(
        json['from_balance_before'],
      ),
      fromBalanceAfter: _operationToNullableDouble(json['from_balance_after']),

      toAccount: _parseOperationAccount(json['to_account']),
      toBalanceBefore: _operationToNullableDouble(json['to_balance_before']),
      toBalanceAfter: _operationToNullableDouble(json['to_balance_after']),
    );
  }
}

// ============================================================
// 操作履歴に含まれる口座情報
// ============================================================

class PersonalAccountOperationAccount {
  const PersonalAccountOperationAccount({
    required this.id,
    required this.bankName,
    required this.accountNumber,
  });

  final int id;
  final String bankName;
  final String accountNumber;

  String get displayName {
    return '$bankName / $accountNumber';
  }

  factory PersonalAccountOperationAccount.fromJson(Map<String, dynamic> json) {
    return PersonalAccountOperationAccount(
      id: _operationToInt(json['id']) ?? 0,
      bankName: json['bank_name']?.toString() ?? '銀行',
      accountNumber: json['account_number']?.toString() ?? '',
    );
  }
}

// ============================================================
// JSON変換
// ============================================================

PersonalAccountOperationAccount? _parseOperationAccount(dynamic value) {
  if (value is! Map) return null;

  return PersonalAccountOperationAccount.fromJson(
    Map<String, dynamic>.from(value),
  );
}

int? _operationToInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;

  return int.tryParse(value.toString());
}

double _operationToDouble(dynamic value) {
  if (value == null) return 0;

  if (value is num) {
    return value.toDouble();
  }

  return double.tryParse(value.toString()) ?? 0;
}

double? _operationToNullableDouble(dynamic value) {
  if (value == null) return null;

  if (value is num) {
    return value.toDouble();
  }

  return double.tryParse(value.toString());
}
