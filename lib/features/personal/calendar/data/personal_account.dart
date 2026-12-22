import 'personal_bank.dart';

class PersonalAccount {
  const PersonalAccount({
    required this.id,
    required this.accountNumber,
    required this.balance,
    this.bankId,
    this.bank,
    this.transactionCount = 0,
    this.registeredAt,
    this.transactions = const [],
  });

  final int id;
  final int? bankId;
  final String accountNumber;
  final double balance;
  final PersonalBank? bank;
  final int transactionCount;
  final DateTime? registeredAt;
  final List<PersonalAccountTransaction> transactions;

  String get bankName => bank?.name ?? '銀行';

  String get displayName {
    return '$bankName / $accountNumber';
  }

  factory PersonalAccount.fromJson(Map<String, dynamic> json) {
    final rawBank = json['bank'];

    final bank = rawBank is Map
        ? PersonalBank.fromJson(Map<String, dynamic>.from(rawBank))
        : null;

    final rawTransactions = json['transactions'];

    final transactions = rawTransactions is List
        ? rawTransactions
              .whereType<Map>()
              .map(
                (item) => PersonalAccountTransaction.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
        : <PersonalAccountTransaction>[];

    return PersonalAccount(
      id: _accountToInt(json['id']) ?? 0,
      bankId: _accountToInt(json['bank_id']) ?? bank?.id,
      accountNumber: json['account_number']?.toString() ?? '',
      balance: _accountToDouble(json['balance']),
      bank: bank,
      transactionCount: _accountToInt(json['transaction_count']) ?? 0,
      registeredAt: DateTime.tryParse(json['registered_at']?.toString() ?? ''),
      transactions: transactions,
    );
  }
}

class PersonalAccountTransaction {
  const PersonalAccountTransaction({
    required this.id,
    required this.transactionType,
    required this.amount,
    required this.date,
    this.category,
    this.paymentMethod,
  });

  final int id;
  final String transactionType;
  final double amount;
  final DateTime date;
  final String? category;
  final String? paymentMethod;

  bool get isIncome => transactionType == 'income';

  bool get isExpense => transactionType == 'expense';

  factory PersonalAccountTransaction.fromJson(Map<String, dynamic> json) {
    final rawDate = json['date']?.toString();

    final parsedDate = DateTime.tryParse(rawDate ?? '');

    if (parsedDate == null) {
      throw FormatException('口座取引の日付を読み取れません: $rawDate');
    }

    final rawType = json['transaction_type']?.toString();

    final String transactionType;

    switch (rawType) {
      case 'income':
        transactionType = 'income';
        break;

      case 'expense':
        transactionType = 'expense';
        break;

      default:
        throw FormatException('不正な収支区分です: $rawType');
    }

    return PersonalAccountTransaction(
      id: _accountToInt(json['id']) ?? 0,
      transactionType: transactionType,
      amount: _accountToDouble(json['amount']),
      date: DateTime(parsedDate.year, parsedDate.month, parsedDate.day),
      category: json['category']?.toString(),
      paymentMethod: json['payment_method']?.toString(),
    );
  }
}

int? _accountToInt(dynamic value) {
  if (value == null) return null;

  if (value is int) return value;

  return int.tryParse(value.toString());
}

double _accountToDouble(dynamic value) {
  if (value == null) return 0;

  if (value is num) return value.toDouble();

  return double.tryParse(value.toString()) ?? 0;
}
