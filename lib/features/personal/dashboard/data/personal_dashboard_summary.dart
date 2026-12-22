class PersonalDashboardSummary {
  const PersonalDashboardSummary({
    required this.total,
    required this.currentMonth,
    required this.currentYear,
    required this.monthly,
    required this.categoryExpense,
  });

  final PeriodSummary total;
  final PeriodSummary currentMonth;
  final PeriodSummary currentYear;
  final List<MonthlySummary> monthly;
  final List<CategoryExpense> categoryExpense;

  factory PersonalDashboardSummary.fromResponse(
    Map<String, dynamic> json,
  ) {
    final personal = json['personal'];

    if (personal is! Map) {
      throw const FormatException(
        '個人用集計データが見つかりません。',
      );
    }

    final data = Map<String, dynamic>.from(personal);

    return PersonalDashboardSummary(
      total: PeriodSummary.fromJson(
        _toMap(data['total']),
      ),
      currentMonth: PeriodSummary.fromJson(
        _toMap(data['current_month']),
      ),
      currentYear: PeriodSummary.fromJson(
        _toMap(data['current_year']),
      ),
      monthly: _toList(data['monthly'])
          .map(MonthlySummary.fromJson)
          .toList(),
      categoryExpense: _toList(data['category_expense'])
          .map(CategoryExpense.fromJson)
          .toList(),
    );
  }
}

class PeriodSummary {
  const PeriodSummary({
    required this.income,
    required this.expense,
    required this.balance,
  });

  final int income;
  final int expense;
  final int balance;

  factory PeriodSummary.fromJson(
    Map<String, dynamic> json,
  ) {
    return PeriodSummary(
      income: _toInt(json['income']),
      expense: _toInt(json['expense']),
      balance: _toInt(json['balance']),
    );
  }
}

class MonthlySummary {
  const MonthlySummary({
    required this.month,
    required this.income,
    required this.expense,
    required this.balance,
  });

  final int month;
  final int income;
  final int expense;
  final int balance;

  factory MonthlySummary.fromJson(
    Map<String, dynamic> json,
  ) {
    return MonthlySummary(
      month: _toInt(json['month']),
      income: _toInt(json['income']),
      expense: _toInt(json['expense']),
      balance: _toInt(json['balance']),
    );
  }
}

class CategoryExpense {
  const CategoryExpense({
    required this.category,
    required this.amount,
  });

  final String category;
  final int amount;

  factory CategoryExpense.fromJson(
    Map<String, dynamic> json,
  ) {
    return CategoryExpense(
      category: json['category']?.toString() ?? '未分類',
      amount: _toInt(json['amount']),
    );
  }
}

Map<String, dynamic> _toMap(dynamic value) {
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }

  return {};
}

List<Map<String, dynamic>> _toList(dynamic value) {
  if (value is! List) {
    return [];
  }

  return value
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList();
}

int _toInt(dynamic value) {
  if (value is num) {
    return value.toInt();
  }

  return int.tryParse(value?.toString() ?? '') ?? 0;
}