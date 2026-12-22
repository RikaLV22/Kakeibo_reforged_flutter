class PersonalTransaction {
  const PersonalTransaction({
    required this.id,
    required this.transactionType,
    required this.amount,
    required this.date,
    this.createdAt,
    this.category,
    this.paymentMethod,
    this.accountId,
    this.user,
  });

  final int id;
  final String transactionType;
  final double amount;
  final DateTime date;
  final DateTime? createdAt;
  final String? category;
  final String? paymentMethod;
  final int? accountId;
  final PersonalTransactionUser? user;

  bool get isIncome => transactionType == 'income';

  bool get isExpense => transactionType == 'expense';

  String get typeLabel => isIncome ? '収入' : '支出';

  String get categoryLabel {
    if (category == null || category!.isEmpty) {
      return '未分類';
    }

    return category!;
  }

  factory PersonalTransaction.fromJson(Map<String, dynamic> json) {
    final rawDate = json['date']?.toString();

    final parsedDate = DateTime.tryParse(rawDate ?? '');

    if (parsedDate == null) {
      throw FormatException('取引の日付を読み取れません: $rawDate');
    }

    final rawTransactionType = json['transaction_type']?.toString();

    final String transactionType;

    switch (rawTransactionType) {
      case 'income':
        transactionType = 'income';
        break;

      case 'expense':
        transactionType = 'expense';
        break;

      default:
        throw FormatException('不正な収支区分です: $rawTransactionType');
    }

    final rawUser = json['user'];

    final user = rawUser is Map
        ? PersonalTransactionUser.fromJson(Map<String, dynamic>.from(rawUser))
        : null;

    return PersonalTransaction(
      id: _toInt(json['id']) ?? 0,
      transactionType: transactionType,
      amount: _toDouble(json['amount']),
      date: DateTime(parsedDate.year, parsedDate.month, parsedDate.day),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      category: json['category']?.toString(),
      paymentMethod: json['payment_method']?.toString(),
      accountId: _toInt(json['account_id']),
      user: user,
    );
  }
}

class PersonalTransactionUser {
  const PersonalTransactionUser({
    this.id,
    this.publicId,
    this.username,
    this.avatarUrl,
    this.backgroundImageUrl,
  });

  final int? id;
  final String? publicId;
  final String? username;
  final String? avatarUrl;
  final String? backgroundImageUrl;

  factory PersonalTransactionUser.fromJson(Map<String, dynamic> json) {
    return PersonalTransactionUser(
      id: _toInt(json['id']),
      publicId: json['public_id']?.toString(),
      username: json['username']?.toString(),
      avatarUrl: json['avatar_url']?.toString(),
      backgroundImageUrl: json['background_image_url']?.toString(),
    );
  }
}

int? _toInt(dynamic value) {
  if (value == null) return null;

  if (value is int) return value;

  return int.tryParse(value.toString());
}

double _toDouble(dynamic value) {
  if (value == null) return 0;

  if (value is num) return value.toDouble();

  return double.tryParse(value.toString()) ?? 0;
}
