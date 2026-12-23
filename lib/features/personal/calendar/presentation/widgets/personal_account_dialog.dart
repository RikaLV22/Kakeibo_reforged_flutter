import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/personal_bank.dart';

/// 口座登録フォームの送信データ
class PersonalAccountFormData {
  const PersonalAccountFormData({
    required this.bankId,
    required this.accountNumber,
    required this.balance,
  });

  final int bankId;
  final String accountNumber;
  final int balance;
}

class PersonalAccountDialog extends StatefulWidget {
  const PersonalAccountDialog({
    super.key,
    required this.banks,
    required this.onSave,
  });

  final List<PersonalBank> banks;
  final Future<void> Function(PersonalAccountFormData data) onSave;

  @override
  State<PersonalAccountDialog> createState() =>
      _PersonalAccountDialogState();
}

class _PersonalAccountDialogState extends State<PersonalAccountDialog> {
  final _formKey = GlobalKey<FormState>();

  final _accountNumberController = TextEditingController();
  final _balanceController = TextEditingController(text: '0');

  int? _selectedBankId;

  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _accountNumberController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final bankId = _selectedBankId;
    final balance = int.tryParse(_balanceController.text.trim());

    if (bankId == null || balance == null) {
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await widget.onSave(
        PersonalAccountFormData(
          bankId: bankId,
          accountNumber: _accountNumberController.text.trim(),
          balance: balance,
        ),
      );

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = '口座の登録に失敗しました。\n$error';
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
    return AlertDialog(
      title: const Text(
        '口座登録',
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '銀行',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),

                DropdownButtonFormField<int>(
                  initialValue: _selectedBankId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    hintText: '銀行を選択してください',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                  items: widget.banks.map((bank) {
                    return DropdownMenuItem<int>(
                      value: bank.id,
                      child: Text(
                        bank.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: _isSaving || widget.banks.isEmpty
                      ? null
                      : (value) {
                          setState(() {
                            _selectedBankId = value;
                            _errorMessage = null;
                          });
                        },
                  validator: (value) {
                    if (value == null) {
                      return '銀行を選択してください。';
                    }
                    return null;
                  },
                ),

                if (widget.banks.isEmpty) ...[
                  const SizedBox(height: 6),
                  const Text(
                    '銀行一覧を取得できませんでした。',
                    style: TextStyle(
                      color: Color(0xFFE56557),
                      fontSize: 12,
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                const Text(
                  '口座番号',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),

                TextFormField(
                  controller: _accountNumberController,
                  enabled: !_isSaving,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  decoration: const InputDecoration(
                    hintText: '口座番号を入力してください',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return '口座番号を入力してください。';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 20),

                const Text(
                  '初期残高',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),

                TextFormField(
                  controller: _balanceController,
                  enabled: !_isSaving,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  decoration: const InputDecoration(
                    hintText: '初期残高を入力してください',
                    suffixText: '円',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return '初期残高を入力してください。';
                    }

                    final amount = int.tryParse(value.trim());

                    if (amount == null) {
                      return '正しい金額を入力してください。';
                    }

                    if (amount < 0) {
                      return '0円以上を入力してください。';
                    }

                    return null;
                  },
                ),

                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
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
          onPressed: _isSaving
              ? null
              : () => Navigator.of(context).pop(false),
          child: const Text('キャンセル'),
        ),
        FilledButton.icon(
          onPressed: _isSaving || widget.banks.isEmpty ? null : _submit,
          icon: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.add),
          label: const Text('登録する'),
        ),
      ],
    );
  }
}
