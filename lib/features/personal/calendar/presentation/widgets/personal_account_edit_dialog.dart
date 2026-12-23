import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/personal_account.dart';
import '../../data/personal_bank.dart';

/// 口座編集フォームの送信データ
class PersonalAccountEditFormData {
  const PersonalAccountEditFormData({
    required this.bankId,
    required this.accountNumber,
  });

  final int bankId;
  final String accountNumber;
}

/// 口座編集ダイアログ
class PersonalAccountEditDialog extends StatefulWidget {
  const PersonalAccountEditDialog({
    super.key,
    required this.account,
    required this.banks,
    required this.onSave,
  });

  final PersonalAccount account;
  final List<PersonalBank> banks;

  final Future<void> Function(PersonalAccountEditFormData data) onSave;

  @override
  State<PersonalAccountEditDialog> createState() =>
      _PersonalAccountEditDialogState();
}

class _PersonalAccountEditDialogState
    extends State<PersonalAccountEditDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _accountNumberController;

  int? _selectedBankId;

  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();

    _accountNumberController = TextEditingController(
      text: widget.account.accountNumber,
    );

    // 現在の銀行が一覧に存在する場合は初期選択する
    final currentBankExists = widget.banks.any(
      (bank) => bank.id == widget.account.bankId,
    );

    _selectedBankId = currentBankExists
        ? widget.account.bankId
        : null;
  }

  @override
  void dispose() {
    _accountNumberController.dispose();
    super.dispose();
  }

  /// 編集内容を送信
  Future<void> _submit() async {
    if (_isSaving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final bankId = _selectedBankId;

    if (bankId == null) {
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await widget.onSave(
        PersonalAccountEditFormData(
          bankId: bankId,
          accountNumber: _accountNumberController.text.trim(),
        ),
      );

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = '口座情報の更新に失敗しました。\n$error';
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
        '口座情報の編集',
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

                const SizedBox(height: 16),

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F4F8),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 18,
                        color: Color(0xFF607D8B),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '口座残高はこの画面では変更できません。'
                          '残高を変更する場合は、残高加算・減算機能を利用してください。',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF546E7A),
                          ),
                        ),
                      ),
                    ],
                  ),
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
          onPressed: _isSaving || widget.banks.isEmpty
              ? null
              : _submit,
          icon: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
              : const Icon(Icons.save),
          label: const Text('更新する'),
        ),
      ],
    );
  }
}
