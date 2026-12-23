import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/personal_account.dart';
import '../../data/personal_transaction.dart';

/// 取引フォームの送信データ
class PersonalTransactionFormData {
  const PersonalTransactionFormData({
    required this.transactionType,
    required this.category,
    required this.amount,
    required this.date,
    required this.paymentMethod,
    required this.accountId,
  });

  final String transactionType;
  final String category;
  final int amount;
  final DateTime date;
  final String paymentMethod;
  final int? accountId;
}

class PersonalTransactionDialog extends StatefulWidget {
  const PersonalTransactionDialog({
    super.key,
    required this.selectedDate,
    required this.accounts,
    this.transaction,
    required this.onSave,
    required this.onDelete,
    this.onOpenAccount,
  });

  final DateTime selectedDate;
  final List<PersonalAccount> accounts;
  final PersonalTransaction? transaction;

  final Future<void> Function(PersonalTransactionFormData data) onSave;

  final Future<void> Function() onDelete;

  final Future<List<PersonalAccount>?> Function()? onOpenAccount;

  @override
  State<PersonalTransactionDialog> createState() =>
      _PersonalTransactionDialogState();
}

class _PersonalTransactionDialogState extends State<PersonalTransactionDialog> {
  static const Color _primary = Color(0xFF20A8CA);
  static const Color _income = Color(0xFF31B985);
  static const Color _expense = Color(0xFFE56557);

  static const List<String> _categories = [
    '食費',
    '交通費',
    '趣味',
    '水道光熱費',
    '家賃',
    '衣類費',
    '医療費',
    '交際費',
    '日用品費',
    '通信費',
    'その他',
  ];

  static const List<String> _paymentMethods = ['現金', 'クレジット', '引き落とし'];

  final TextEditingController _amountController = TextEditingController();

  late DateTime _date;

  String _transactionType = '';
  String _category = '';
  String _paymentMethod = '';

  String _incomeSource = 'cash';

  int? _selectedAccountId;

  bool _isEditing = false;
  bool _isSaving = false;

  String? _errorMessage;

  late List<PersonalAccount> _accounts;

  bool get _isIncome => _transactionType == 'income';

  bool get _isExpense => _transactionType == 'expense';

  PersonalTransaction? get _transaction => widget.transaction;

  @override
  void initState() {
    super.initState();

    _accounts = List<PersonalAccount>.of(widget.accounts);
    _date = _dateOnly(widget.selectedDate);

    if (_transaction == null) {
      _isEditing = true;
      return;
    }

    _initializeFromTransaction(_transaction!);
  }

  void _initializeFromTransaction(PersonalTransaction transaction) {
    _transactionType = transaction.transactionType;

    _category = transaction.isIncome ? '収入' : transaction.category ?? '';

    _amountController.text = transaction.amount.round().toString();

    _date = _dateOnly(transaction.date);

    _paymentMethod = transaction.paymentMethod ?? '';

    _selectedAccountId = transaction.accountId;

    _incomeSource = transaction.isIncome && transaction.accountId != null
        ? 'account'
        : 'cash';
  }

  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  String _formatYen(num value) {
    final digits = value.abs().round().toString();
    final buffer = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write(',');
      }

      buffer.write(digits[i]);
    }

    return buffer.toString();
  }

  String _formatDate(DateTime date) {
    const weekdays = ['月', '火', '水', '木', '金', '土', '日'];

    return '${date.year}年${date.month}月${date.day}日'
        '（${weekdays[date.weekday - 1]}）';
  }

  String _selectedAccountName() {
    final accountId = _transaction?.accountId ?? _selectedAccountId;

    if (accountId == null) {
      return '未設定';
    }

    for (final account in _accounts) {
      if (account.id == accountId) {
        return account.displayName;
      }
    }

    return '不明';
  }

  void _changeTransactionType(String type) {
    setState(() {
      _transactionType = type;
      _errorMessage = null;

      if (type == 'income') {
        _category = '収入';
        _paymentMethod = '-';
        _incomeSource = 'cash';
        _selectedAccountId = null;
        return;
      }

      if (type == 'expense') {
        if (_category == '収入') {
          _category = '';
        }

        if (_paymentMethod == '-') {
          _paymentMethod = '';
        }

        _incomeSource = 'cash';
        _selectedAccountId = null;
      }
    });
  }

  void _changeIncomeSource(String source) {
    setState(() {
      _incomeSource = source;
      _errorMessage = null;

      if (source == 'cash') {
        _selectedAccountId = null;
      } else if (_selectedAccountId == null && _accounts.isNotEmpty) {
        _selectedAccountId = _accounts.first.id;
      }
    });
  }

  void _changePaymentMethod(String? method) {
    if (method == null) return;

    setState(() {
      _paymentMethod = method;
      _errorMessage = null;

      if (method != '引き落とし') {
        _selectedAccountId = null;
      } else if (_selectedAccountId == null && _accounts.isNotEmpty) {
        _selectedAccountId = _accounts.first.id;
      }
    });
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: '取引日を選択',
      cancelText: 'キャンセル',
      confirmText: '決定',
    );

    if (selected == null || !mounted) return;

    setState(() {
      _date = _dateOnly(selected);
      _errorMessage = null;
    });
  }

  bool _validateForm() {
    if (!_isIncome && !_isExpense) {
      _showError('収支種別を選択してください');
      return false;
    }

    final amount = int.tryParse(_amountController.text.trim());

    if (amount == null || amount <= 0) {
      _showError('金額は1円以上で入力してください');
      return false;
    }

    if (_isIncome) {
      if (_incomeSource == 'account' && _selectedAccountId == null) {
        _showError('入金先の口座を選択してください');
        return false;
      }
    }

    if (_isExpense) {
      if (_category.isEmpty) {
        _showError('カテゴリーを選択してください');
        return false;
      }

      if (_paymentMethod.isEmpty) {
        _showError('支払方法を選択してください');
        return false;
      }

      if (_paymentMethod == '引き落とし' && _selectedAccountId == null) {
        _showError('引き落とし口座を選択してください');
        return false;
      }
    }

    return true;
  }

  void _showError(String message) {
    setState(() {
      _errorMessage = message;
    });
  }

  Future<void> _handleSave() async {
    if (_isSaving || !_validateForm()) {
      return;
    }

    final amount = int.parse(_amountController.text.trim());

    final category = _isIncome ? '収入' : _category;

    final paymentMethod = _isIncome ? '-' : _paymentMethod;

    int? accountId;

    if (_isIncome && _incomeSource == 'account') {
      accountId = _selectedAccountId;
    }

    if (_isExpense && _paymentMethod == '引き落とし') {
      accountId = _selectedAccountId;
    }

    final data = PersonalTransactionFormData(
      transactionType: _transactionType,
      category: category,
      amount: amount,
      date: _date,
      paymentMethod: paymentMethod,
      accountId: accountId,
    );

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await widget.onSave(data);

      if (!mounted) return;

      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
        _errorMessage = '保存できませんでした。\n$error';
      });
    }
  }

  Future<void> _handleDelete() async {
    if (_isSaving || _transaction == null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('取引の削除'),
          content: const Text(
            'この取引を削除しますか？\n'
            '削除した取引は元に戻せません。',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('キャンセル'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _expense),
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('削除する'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await widget.onDelete();

      if (!mounted) return;

      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
        _errorMessage = '削除できませんでした。\n$error';
      });
    }
  }

  void _startEdit() {
    setState(() {
      _isEditing = true;
      _errorMessage = null;
    });
  }

  Widget _buildHeader() {
    final title = _transaction == null
        ? '家計簿をつける'
        : _isEditing
        ? '取引を編集'
        : '取引詳細';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 12, 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TRANSACTION',
                  style: TextStyle(
                    color: _primary,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF244854),
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatDate(_date),
                  style: const TextStyle(
                    color: Color(0xFF8EA4AC),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: '閉じる',
            onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close, color: Color(0xFF68838D)),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorMessage() {
    if (_errorMessage == null) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF2F0),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFFF2C8C2)),
      ),
      child: Text(
        _errorMessage!,
        style: const TextStyle(
          color: Color(0xFFD14F42),
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildDetailItem({
    required String label,
    required String value,
    Color? valueColor,
    bool large = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FCFD),
        border: Border.all(color: const Color(0xFFE0EDF0)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF9AADB4),
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? const Color(0xFF2E515D),
              fontSize: large ? 17 : 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetails() {
    final transaction = _transaction!;

    final isIncome = transaction.isIncome;

    final color = isIncome ? _income : _expense;

    final amount =
        '${isIncome ? '+' : '-'}'
        '¥${_formatYen(transaction.amount)}';

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildDetailItem(
                label: 'TYPE',
                value: isIncome ? '収入' : '支出',
                valueColor: color,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _buildDetailItem(
                label: 'AMOUNT',
                value: amount,
                valueColor: color,
                large: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: _buildDetailItem(
                label: 'CATEGORY',
                value: transaction.categoryLabel,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _buildDetailItem(
                label: 'PAYMENT',
                value: transaction.paymentMethod?.isNotEmpty == true
                    ? transaction.paymentMethod!
                    : '未設定',
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: _buildDetailItem(
                label: 'DATE',
                value: _formatDate(transaction.date),
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        _buildDetailItem(label: 'ACCOUNT', value: _selectedAccountName()),
      ],
    );
  }

  Widget _buildTypeSelector() {
    return Row(
      children: [
        Expanded(
          child: _buildTypeButton(label: '収入', type: 'income', color: _income),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildTypeButton(
            label: '支出',
            type: 'expense',
            color: _expense,
          ),
        ),
      ],
    );
  }

  Widget _buildTypeButton({
    required String label,
    required String type,
    required Color color,
  }) {
    final selected = _transactionType == type;

    return InkWell(
      onTap: _isSaving ? null : () => _changeTransactionType(type),
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.10)
              : const Color(0xFFF1F3F6),
          border: Border.all(
            color: selected ? color : const Color(0xFFE1E7EA),
            width: selected ? 1.4 : 1,
          ),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 13,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }

  Widget _buildFormLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF607B85),
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({String? hint, String? prefix}) {
    return InputDecoration(
      hintText: hint,
      prefixText: prefix,
      filled: true,
      fillColor: const Color(0xFFFBFDFE),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Color(0xFFCFE1E6)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Color(0xFFCFE1E6)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: _primary, width: 1.5),
      ),
    );
  }

  Widget _buildCategoryField() {
    if (_isIncome) {
      return TextFormField(
        initialValue: '収入',
        readOnly: true,
        decoration: _inputDecoration(),
      );
    }

    final options = [..._categories];

    if (_category.isNotEmpty && !options.contains(_category)) {
      options.add(_category);
    }

    return DropdownButtonFormField<String>(
      key: ValueKey<String>('category-$_category'),
      initialValue: _category.isEmpty ? null : _category,
      isExpanded: true,
      decoration: _inputDecoration(hint: 'カテゴリーを選択してください'),
      items: options.map((category) {
        return DropdownMenuItem<String>(value: category, child: Text(category));
      }).toList(),
      onChanged: _isSaving
          ? null
          : (value) {
              setState(() {
                _category = value ?? '';
                _errorMessage = null;
              });
            },
    );
  }

  Widget _buildAmountField() {
    return TextField(
      controller: _amountController,
      enabled: !_isSaving,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: _inputDecoration(hint: '金額を入力してください', prefix: '¥ '),
    );
  }

  Widget _buildDateField() {
    return InkWell(
      onTap: _isSaving ? null : _selectDate,
      borderRadius: BorderRadius.circular(9),
      child: InputDecorator(
        decoration: _inputDecoration(),
        child: Row(
          children: [
            Expanded(
              child: Text(
                _formatDate(_date),
                style: const TextStyle(
                  color: Color(0xFF294C58),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(
              Icons.calendar_month_outlined,
              color: _primary,
              size: 19,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSourceButton({required String label, required String source}) {
    final selected = _incomeSource == source;

    return Expanded(
      child: OutlinedButton(
        onPressed: _isSaving ? null : () => _changeIncomeSource(source),
        style: OutlinedButton.styleFrom(
          foregroundColor: selected ? _primary : const Color(0xFF607B85),
          backgroundColor: selected ? const Color(0xFFEAF8FB) : Colors.white,
          side: BorderSide(
            color: selected ? _primary : const Color(0xFFD5E5EA),
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  Widget _buildIncomeSourceField() {
    return Row(
      children: [
        _buildSourceButton(label: '現金', source: 'cash'),
        const SizedBox(width: 8),
        _buildSourceButton(label: '口座', source: 'account'),
      ],
    );
  }

  Widget _buildPaymentMethodField() {
    return DropdownButtonFormField<String>(
      key: ValueKey<String>('payment-$_paymentMethod'),
      initialValue:
          _paymentMethod.isEmpty || !_paymentMethods.contains(_paymentMethod)
          ? null
          : _paymentMethod,
      isExpanded: true,
      decoration: _inputDecoration(hint: '支払方法を選択してください'),
      items: _paymentMethods.map((method) {
        return DropdownMenuItem<String>(value: method, child: Text(method));
      }).toList(),
      onChanged: _isSaving ? null : _changePaymentMethod,
    );
  }

  Future<void> _handleOpenAccount() async {
    final callback = widget.onOpenAccount;
    if (callback == null || _isSaving) return;

    final existingIds = _accounts.map((account) => account.id).toSet();

    try {
      final updatedAccounts = await callback();
      if (!mounted || updatedAccounts == null) return;

      PersonalAccount? newlyAddedAccount;

      for (final account in updatedAccounts) {
        if (!existingIds.contains(account.id)) {
          newlyAddedAccount = account;
          break;
        }
      }

      setState(() {
        _accounts = List<PersonalAccount>.of(updatedAccounts);

        if (newlyAddedAccount != null) {
          _selectedAccountId = newlyAddedAccount.id;
        } else if (_selectedAccountId == null && _accounts.isNotEmpty) {
          _selectedAccountId = _accounts.first.id;
        }

        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = '口座一覧を更新できませんでした。\\n$error';
      });
    }
  }

  Widget _buildAccountField() {
    final availableIds = _accounts.map((account) => account.id).toSet();

    final selectedId = availableIds.contains(_selectedAccountId)
        ? _selectedAccountId
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<int>(
          key: ValueKey<int?>(selectedId),
          initialValue: selectedId,
          isExpanded: true,
          decoration: _inputDecoration(
            hint: _accounts.isEmpty ? '登録済みの口座がありません' : '口座を選択してください',
          ),
          items: _accounts.map((account) {
            return DropdownMenuItem<int>(
              value: account.id,
              child: Text(
                '${account.displayName} '
                '(残高: ${_formatYen(account.balance)}円)',
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: _isSaving || _accounts.isEmpty
              ? null
              : (value) {
                  setState(() {
                    _selectedAccountId = value;
                    _errorMessage = null;
                  });
                },
        ),
        if (widget.onOpenAccount != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _isSaving
                  ? null
                  : () async {
                      await _handleOpenAccount();
                    },
              icon: const Icon(Icons.add, size: 17),
              label: const Text('口座登録'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildFormLabel('収支区分'),
        _buildTypeSelector(),

        const SizedBox(height: 16),

        _buildFormLabel('カテゴリ'),
        _buildCategoryField(),

        const SizedBox(height: 16),

        _buildFormLabel('金額'),
        _buildAmountField(),

        const SizedBox(height: 16),

        _buildFormLabel('日付'),
        _buildDateField(),

        if (_isIncome) ...[
          const SizedBox(height: 16),
          _buildFormLabel('入金先'),
          _buildIncomeSourceField(),

          if (_incomeSource == 'account') ...[
            const SizedBox(height: 16),
            _buildFormLabel('口座'),
            _buildAccountField(),
          ],
        ],

        if (_isExpense) ...[
          const SizedBox(height: 16),
          _buildFormLabel('支払方法'),
          _buildPaymentMethodField(),

          if (_paymentMethod == '引き落とし') ...[
            const SizedBox(height: 16),
            _buildFormLabel('口座'),
            _buildAccountField(),
          ],
        ],
      ],
    );
  }

  Widget _buildFooter() {
    if (_isEditing) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 13, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                child: const Text('キャンセル'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                onPressed: _isSaving ? null : _handleSave,
                style: FilledButton.styleFrom(backgroundColor: _primary),
                child: _isSaving
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(_transaction == null ? '追加' : '保存'),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 16),
      child: Row(
        children: [
          TextButton(
            onPressed: _isSaving ? null : _handleDelete,
            style: TextButton.styleFrom(foregroundColor: _expense),
            child: const Text('削除'),
          ),
          const Spacer(),
          OutlinedButton(
            onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
            child: const Text('閉じる'),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: _isSaving ? null : _startEdit,
            style: FilledButton.styleFrom(backgroundColor: _primary),
            child: const Text('編集'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDetail = !_isEditing;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFC8E0E7)),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 560,
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(),

            const Divider(height: 1, color: Color(0xFFE5EEF1)),

            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildErrorMessage(),

                    if (_errorMessage != null) const SizedBox(height: 12),

                    if (isDetail) _buildDetails() else _buildForm(),
                  ],
                ),
              ),
            ),

            const Divider(height: 1, color: Color(0xFFE5EEF1)),

            _buildFooter(),
          ],
        ),
      ),
    );
  }
}
