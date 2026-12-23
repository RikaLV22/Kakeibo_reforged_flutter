import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/personal_transaction.dart';

class PersonalTransactionCalendar extends StatefulWidget {
  const PersonalTransactionCalendar({
    super.key,
    required this.transactions,
    this.initialSelectedDate,
    this.onDateSelected,
    this.onTransactionTap,
    this.compact = false,
  });

  final List<PersonalTransaction> transactions;
  final DateTime? initialSelectedDate;
  final ValueChanged<DateTime>? onDateSelected;
  final ValueChanged<PersonalTransaction>? onTransactionTap;

  /// ダッシュボードなどで使用するコンパクト表示
  final bool compact;

  @override
  State<PersonalTransactionCalendar> createState() =>
      _PersonalTransactionCalendarState();
}

class _PersonalTransactionCalendarState
    extends State<PersonalTransactionCalendar> {
  static const Color _primaryColor = Color(0xFF20A8CA);
  static const Color _incomeColor = Color(0xFF31B985);
  static const Color _expenseColor = Color(0xFFE56557);

  static const List<String> _weekdays = ['月', '火', '水', '木', '金', '土', '日'];

  late DateTime _focusedMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();

    final initialDate = _dateOnly(widget.initialSelectedDate ?? DateTime.now());

    _selectedDate = initialDate;

    _focusedMonth = DateTime(initialDate.year, initialDate.month);
  }

  @override
  void didUpdateWidget(covariant PersonalTransactionCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.initialSelectedDate != oldWidget.initialSelectedDate &&
        widget.initialSelectedDate != null) {
      final newDate = _dateOnly(widget.initialSelectedDate!);

      _selectedDate = newDate;

      _focusedMonth = DateTime(newDate.year, newDate.month);
    }
  }

  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  // 月間カレンダーの日付一覧
  // 月曜日始まり
  List<DateTime> _buildCalendarDays() {
    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);

    final lastDay = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0);

    final leadingDays = firstDay.weekday - 1;
    final totalDays = leadingDays + lastDay.day;
    final weekCount = (totalDays / 7).ceil();

    final startDate = firstDay.subtract(Duration(days: leadingDays));

    return List.generate(
      weekCount * 7,
      (index) => startDate.add(Duration(days: index)),
    );
  }

  int get _weekCount {
    return (_buildCalendarDays().length / 7).ceil();
  }

  List<PersonalTransaction> _transactionsForDate(DateTime date) {
    final result = widget.transactions
        .where((transaction) => _isSameDay(transaction.date, date))
        .toList();

    result.sort((a, b) => b.id.compareTo(a.id));

    return result;
  }

  // 前月・翌月移動
  void _changeMonth(int difference) {
    final nextMonth = DateTime(
      _focusedMonth.year,
      _focusedMonth.month + difference,
      1,
    );

    final lastDay = DateTime(nextMonth.year, nextMonth.month + 1, 0).day;

    final newSelectedDate = DateTime(
      nextMonth.year,
      nextMonth.month,
      math.min(_selectedDate.day, lastDay),
    );

    setState(() {
      _focusedMonth = nextMonth;
      _selectedDate = newSelectedDate;
    });
  }

  // 今日へ移動
  void _selectToday() {
    final today = _dateOnly(DateTime.now());

    setState(() {
      _selectedDate = today;

      _focusedMonth = DateTime(today.year, today.month);
    });
  }

  // 日付セルがタップされた場合のみ通知
  void _selectDate(DateTime date) {
    setState(() {
      _selectedDate = _dateOnly(date);

      _focusedMonth = DateTime(date.year, date.month);
    });

    widget.onDateSelected?.call(_selectedDate);
  }

  String _formatCompactAmount(double amount) {
    final value = amount.abs();

    if (value >= 100000000) {
      return '${_compactNumber(value / 100000000)}億';
    }

    if (value >= 10000) {
      return '${_compactNumber(value / 10000)}万';
    }

    if (value >= 1000) {
      return '${_compactNumber(value / 1000)}千';
    }

    return value.toStringAsFixed(0);
  }

  String _compactNumber(double value) {
    final result = value.toStringAsFixed(1);

    if (result.endsWith('.0')) {
      return result.substring(0, result.length - 2);
    }

    return result;
  }

  String _formatAmount(double amount) {
    final digits = amount.abs().round().toString();
    final groups = <String>[];

    for (int end = digits.length; end > 0; end -= 3) {
      final start = math.max(0, end - 3);

      groups.insert(0, digits.substring(start, end));
    }

    return groups.join(',');
  }

  String _formatSelectedDate(DateTime date) {
    final weekday = _weekdays[date.weekday - 1];

    return '${date.year}年${date.month}月${date.day}日（$weekday）';
  }

  @override
  Widget build(BuildContext context) {
    final calendarDays = _buildCalendarDays();

    final selectedTransactions = _transactionsForDate(_selectedDate);

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE9EDF5)),
      ),
      child: Padding(
        padding: EdgeInsets.all(widget.compact ? 10 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildTitle(),

            SizedBox(height: widget.compact ? 8 : 18),

            _buildMonthHeader(),

            SizedBox(height: widget.compact ? 6 : 16),

            _buildWeekdayHeader(),

            SizedBox(height: widget.compact ? 3 : 8),

            _buildCalendarGrid(calendarDays),

            SizedBox(height: widget.compact ? 8 : 18),

            const Divider(color: Color(0xFFE9EDF5), height: 1),

            SizedBox(height: widget.compact ? 8 : 16),

            _buildSelectedDayHeader(),

            SizedBox(height: widget.compact ? 6 : 12),

            _buildSelectedDayTransactions(selectedTransactions),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // タイトル
  // ============================================================

  Widget _buildTitle() {
    if (widget.compact) {
      return Row(
        children: [
          const Icon(
            Icons.calendar_month_outlined,
            color: _primaryColor,
            size: 18,
          ),
          const SizedBox(width: 7),
          const Text(
            'マイ家計簿',
            style: TextStyle(
              color: Color(0xFF244854),
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
          const Spacer(),
          Text(
            'MY CALENDAR',
            style: TextStyle(
              color: _primaryColor.withValues(alpha: 0.8),
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.3,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'MY CALENDAR',
          style: TextStyle(
            color: _primaryColor,
            fontSize: 9,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'マイ家計簿',
          style: TextStyle(
            color: Color(0xFF244854),
            fontSize: 19,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '日付を選択して取引を確認できます。',
          style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 11),
        ),
      ],
    );
  }

  // ============================================================
  // 月表示
  // ============================================================

  Widget _buildMonthHeader() {
    return Row(
      children: [
        IconButton(
          onPressed: () => _changeMonth(-1),
          tooltip: '前の月',
          visualDensity: VisualDensity.compact,
          padding: widget.compact ? EdgeInsets.zero : null,
          constraints: widget.compact
              ? const BoxConstraints(minWidth: 30, minHeight: 30)
              : null,
          icon: Icon(
            Icons.chevron_left,
            size: widget.compact ? 21 : 25,
            color: const Color(0xFF607B85),
          ),
        ),

        Expanded(
          child: Center(
            child: Text(
              '${_focusedMonth.year}年${_focusedMonth.month}月',
              style: TextStyle(
                color: const Color(0xFF244854),
                fontSize: widget.compact ? 13 : 17,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),

        TextButton(
          onPressed: _selectToday,
          style: TextButton.styleFrom(
            foregroundColor: _primaryColor,
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 6 : 9,
              vertical: widget.compact ? 3 : 5,
            ),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            '今日',
            style: TextStyle(
              fontSize: widget.compact ? 10 : 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),

        IconButton(
          onPressed: () => _changeMonth(1),
          tooltip: '次の月',
          visualDensity: VisualDensity.compact,
          padding: widget.compact ? EdgeInsets.zero : null,
          constraints: widget.compact
              ? const BoxConstraints(minWidth: 30, minHeight: 30)
              : null,
          icon: Icon(
            Icons.chevron_right,
            size: widget.compact ? 21 : 25,
            color: const Color(0xFF607B85),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 曜日ヘッダー
  // ============================================================

  Widget _buildWeekdayHeader() {
    return Row(
      children: List.generate(7, (index) {
        final color = index == 5
            ? const Color(0xFF4386C6)
            : index == 6
            ? _expenseColor
            : const Color(0xFF82949C);

        return Expanded(
          child: Center(
            child: Text(
              _weekdays[index],
              style: TextStyle(
                color: color,
                fontSize: widget.compact ? 9 : 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        );
      }),
    );
  }

  // ============================================================
  // カレンダーグリッド
  // ============================================================

  Widget _buildCalendarGrid(List<DateTime> calendarDays) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cellWidth = constraints.maxWidth / 7;

        final cellHeight = widget.compact
            ? math.max(34.0, cellWidth * 0.82)
            : math.max(66.0, cellWidth * 1.38);

        final spacing = widget.compact ? 2.0 : 4.0;

        final gridHeight = cellHeight * _weekCount + spacing * (_weekCount - 1);

        return SizedBox(
          height: gridHeight,
          child: GridView.builder(
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: calendarDays.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: spacing,
              mainAxisSpacing: spacing,
              mainAxisExtent: cellHeight,
            ),
            itemBuilder: (context, index) {
              final date = calendarDays[index];

              return _buildDayCell(date);
            },
          ),
        );
      },
    );
  }

  // ============================================================
  // 日付セル
  // ============================================================

  Widget _buildDayCell(DateTime date) {
    final isCurrentMonth =
        date.month == _focusedMonth.month && date.year == _focusedMonth.year;

    final isSelected = _isSameDay(date, _selectedDate);

    final isToday = _isSameDay(date, DateTime.now());

    final dayTransactions = _transactionsForDate(date);

    Color dayTextColor = const Color(0xFF526B75);

    if (!isCurrentMonth) {
      dayTextColor = const Color(0xFFD0D8DC);
    } else if (date.weekday == DateTime.sunday) {
      dayTextColor = _expenseColor;
    } else if (date.weekday == DateTime.saturday) {
      dayTextColor = const Color(0xFF4386C6);
    }

    final visibleEventCount = widget.compact ? 1 : 2;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _selectDate(date),
        borderRadius: BorderRadius.circular(9),
        child: Container(
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFFEAF8FB)
                : const Color(0xFFFBFDFE),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: isSelected ? _primaryColor : const Color(0xFFE9EFF2),
              width: isSelected ? 1.4 : 0.7,
            ),
          ),
          padding: EdgeInsets.all(widget.compact ? 2 : 3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: widget.compact ? 18 : 20,
                  height: widget.compact ? 18 : 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected ? _primaryColor : Colors.transparent,
                    shape: BoxShape.circle,
                    border: isToday && !isSelected
                        ? Border.all(color: _primaryColor, width: 1)
                        : null,
                  ),
                  child: Text(
                    '${date.day}',
                    style: TextStyle(
                      color: isSelected ? Colors.white : dayTextColor,
                      fontSize: widget.compact ? 9 : 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),

              SizedBox(height: widget.compact ? 1 : 3),

              ...dayTransactions
                  .take(visibleEventCount)
                  .map(_buildCalendarEvent),

              if (dayTransactions.length > visibleEventCount)
                Padding(
                  padding: EdgeInsets.only(
                    left: 2,
                    top: widget.compact ? 0 : 1,
                  ),
                  child: Text(
                    '+${dayTransactions.length - visibleEventCount}',
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    style: TextStyle(
                      color: const Color(0xFF82949C),
                      fontSize: widget.compact ? 7 : 8,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // カレンダー内の取引イベント
  // ============================================================

  Widget _buildCalendarEvent(PersonalTransaction transaction) {
    final color = transaction.isIncome ? _incomeColor : _expenseColor;

    final amount = _formatCompactAmount(transaction.amount);

    final sign = transaction.isIncome ? '+' : '-';

    return GestureDetector(
      onTap: widget.onTransactionTap == null
          ? null
          : () => widget.onTransactionTap!(transaction),
      child: Container(
        height: widget.compact ? 9 : 13,
        margin: EdgeInsets.only(bottom: widget.compact ? 1 : 2),
        padding: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: transaction.isIncome
              ? const Color(0xFFEFFBF6)
              : const Color(0xFFFFF2F0),
          borderRadius: BorderRadius.circular(3),
          border: Border(left: BorderSide(color: color, width: 2)),
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            '$sign$amount',
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.clip,
            style: TextStyle(
              color: color,
              fontSize: widget.compact ? 6.5 : 8,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // 選択日のヘッダー
  // ============================================================

  Widget _buildSelectedDayHeader() {
    return Row(
      children: [
        Icon(
          Icons.event_note_outlined,
          size: widget.compact ? 15 : 17,
          color: _primaryColor,
        ),

        const SizedBox(width: 7),

        Expanded(
          child: Text(
            _formatSelectedDate(_selectedDate),
            style: TextStyle(
              color: const Color(0xFF244854),
              fontSize: widget.compact ? 11 : 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),

        Text(
          '${_transactionsForDate(_selectedDate).length}件',
          style: TextStyle(
            color: const Color(0xFF91A5AD),
            fontSize: widget.compact ? 9 : 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 選択日の取引一覧
  // ============================================================

  Widget _buildSelectedDayTransactions(List<PersonalTransaction> transactions) {
    if (transactions.isEmpty) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          vertical: widget.compact ? 9 : 22,
          horizontal: 12,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FBFC),
          borderRadius: BorderRadius.circular(10),
        ),
        child: widget.compact
            ? Center(
                child: Text(
                  'この日の取引はありません',
                  style: TextStyle(
                    color: Colors.blueGrey.shade400,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            : Column(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 25,
                    color: Colors.blueGrey.shade200,
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'この日の取引はありません',
                    style: TextStyle(
                      color: Colors.blueGrey.shade400,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
      );
    }

    final visibleTransactions = widget.compact
        ? transactions.take(2).toList()
        : transactions;

    return Column(
      children: [
        ...visibleTransactions.map(_buildSelectedDayTransaction),

        if (widget.compact && transactions.length > 2)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                'ほか ${transactions.length - 2} 件',
                style: const TextStyle(
                  color: Color(0xFF82949C),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ============================================================
  // 選択日の取引行
  // ============================================================

  Widget _buildSelectedDayTransaction(PersonalTransaction transaction) {
    final isIncome = transaction.isIncome;

    final color = isIncome ? _incomeColor : _expenseColor;

    final backgroundColor = isIncome
        ? const Color(0xFFEFFBF6)
        : const Color(0xFFFFF2F0);

    final sign = isIncome ? '+' : '-';

    final paymentMethod = transaction.paymentMethod ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFBFDFE),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE9EFF2)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTransactionTap == null
              ? null
              : () => widget.onTransactionTap!(transaction),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 8 : 12,
              vertical: widget.compact ? 6 : 11,
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.compact ? 6 : 8,
                    vertical: widget.compact ? 3 : 5,
                  ),
                  decoration: BoxDecoration(
                    color: backgroundColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    isIncome ? '収入' : '支出',
                    style: TextStyle(
                      color: color,
                      fontSize: widget.compact ? 9 : 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),

                const SizedBox(width: 9),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transaction.categoryLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: const Color(0xFF345461),
                          fontSize: widget.compact ? 10 : 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      if (!widget.compact &&
                          paymentMethod.isNotEmpty &&
                          paymentMethod != '-')
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            paymentMethod,
                            style: const TextStyle(
                              color: Color(0xFF91A5AD),
                              fontSize: 9,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(width: 5),

                Text(
                  '$sign${_formatAmount(transaction.amount)}円',
                  style: TextStyle(
                    color: color,
                    fontSize: widget.compact ? 10 : 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),

                if (widget.onTransactionTap != null)
                  const Padding(
                    padding: EdgeInsets.only(left: 3),
                    child: Icon(
                      Icons.chevron_right,
                      size: 15,
                      color: Color(0xFFB0C0C5),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
