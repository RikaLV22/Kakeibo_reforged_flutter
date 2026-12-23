import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/personal_account.dart';

class PersonalAccountTransferDialog extends StatefulWidget {
  const PersonalAccountTransferDialog({
    super.key,
    required this.sourceAccount,
    required this.accounts,
    required this.onSave,
  });

  final PersonalAccount sourceAccount;
  final List<PersonalAccount> accounts;

  final Future<void> Function(int toAccountId, int amount) onSave;

  @override
  State<PersonalAccountTransferDialog> createState() =>
      _PersonalAccountTransferDialogState();
}

class _PersonalAccountTransferDialogState
    extends State<PersonalAccountTransferDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();

  int? _selectedAccountId;
  bool _isSaving = false;
  String? _errorMessage;

  List<PersonalAccount> get _destinationAccounts {
    return widget.accounts
        .where((account) => account.id != widget.sourceAccount.id)
        .toList();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) return;

    if (!_formKey.currentState!.validate()) return;

    final destinationId = _selectedAccountId;
    final amount = int.tryParse(_amountController.text.trim());

    if (destinationId == null || amount == null || amount <= 0) {
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await widget.onSave(destinationId, amount);

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = '口座間振替に失敗しました。\n$error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final destinations = _destinationAccounts;

    return AlertDialog(
      title: const Text(
        '口座間振替',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      ),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '振替元',
                  style: TextStyle(fontSize: 12, color: Color(0xFF8A94A6)),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F7FA),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    widget.sourceAccount.displayName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                const Text(
                  '振替先',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),

                DropdownButtonFormField<int>(
                  key: ValueKey<int?>(_selectedAccountId),
                  initialValue: _selectedAccountId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    hintText: '振替先の口座を選択してください',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                  items: destinations.map((account) {
                    return DropdownMenuItem<int>(
                      value: account.id,
                      child: Text(
                        '${account.displayName} '
                        '(残高: ${_formatYen(account.balance)}円)',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: _isSaving || destinations.isEmpty
                      ? null
                      : (value) {
                          setState(() {
                            _selectedAccountId = value;
                            _errorMessage = null;
                          });
                        },
                  validator: (value) {
                    if (value == null) {
                      return '振替先を選択してください。';
                    }
                    return null;
                  },
                ),

                if (destinations.isEmpty) ...[
                  const SizedBox(height: 8),
                  const Text(
                    '振替先に指定できる口座がありません。',
                    style: TextStyle(color: Color(0xFFE56557), fontSize: 12),
                  ),
                ],

                const SizedBox(height: 18),

                const Text(
                  '振替金額',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),

                TextFormField(
                  controller: _amountController,
                  enabled: !_isSaving,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    hintText: '振替金額を入力してください',
                    suffixText: '円',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return '金額を入力してください。';
                    }

                    final amount = int.tryParse(value.trim());

                    if (amount == null || amount <= 0) {
                      return '1円以上の金額を入力してください。';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 8),

                const Text(
                  '振替元の残高を超える金額は指定できません。',
                  style: TextStyle(color: Color(0xFF8A94A6), fontSize: 11),
                ),

                if (_errorMessage != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F0),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        color: Color(0xFFE56557),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('キャンセル'),
        ),
        FilledButton.icon(
          onPressed: _isSaving || destinations.isEmpty ? null : _submit,
          icon: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.swap_horiz),
          label: const Text('振替する'),
        ),
      ],
    );
  }
}

String _formatYen(double value) {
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
