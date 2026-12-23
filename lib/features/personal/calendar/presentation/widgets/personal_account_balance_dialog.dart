import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class PersonalAccountBalanceDialog extends StatefulWidget {
  const PersonalAccountBalanceDialog({
    super.key,
    required this.isDeposit,
    required this.onSave,
  });

  final bool isDeposit;
  final Future<void> Function(int amount) onSave;

  @override
  State<PersonalAccountBalanceDialog> createState() =>
      _PersonalAccountBalanceDialogState();
}

class _PersonalAccountBalanceDialogState
    extends State<PersonalAccountBalanceDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();

  bool _isSaving = false;
  String? _errorMessage;

  String get _title => widget.isDeposit ? '残高を加算' : '残高を減算';

  String get _description {
    return widget.isDeposit
        ? '口座残高に追加する金額を入力してください。'
        : '口座残高から差し引く金額を入力してください。';
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final amount = int.tryParse(_amountController.text.trim());

    if (amount == null || amount <= 0) {
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await widget.onSave(amount);

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = '残高の更新に失敗しました。\n$error';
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
    final accentColor = widget.isDeposit
        ? const Color(0xFF31B985)
        : const Color(0xFFE56557);

    return AlertDialog(
      title: Text(
        _title,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      ),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _description,
                style: const TextStyle(color: Color(0xFF8A94A6), fontSize: 13),
              ),
              const SizedBox(height: 20),
              const Text(
                '金額',
                style: TextStyle(
                  color: Color(0xFF293241),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _amountController,
                autofocus: true,
                enabled: !_isSaving,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  hintText: '金額を入力してください',
                  suffixText: '円',
                  prefixIcon: Icon(
                    widget.isDeposit
                        ? Icons.add_circle_outline
                        : Icons.remove_circle_outline,
                    color: accentColor,
                  ),
                  border: const OutlineInputBorder(),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return '金額を入力してください。';
                  }

                  final amount = int.tryParse(value.trim());

                  if (amount == null) {
                    return '正しい金額を入力してください。';
                  }

                  if (amount <= 0) {
                    return '1円以上を入力してください。';
                  }

                  return null;
                },
              ),
              if (!widget.isDeposit) ...[
                const SizedBox(height: 10),
                const Text(
                  '残高を超える金額は減算できません。',
                  style: TextStyle(color: Color(0xFF8A94A6), fontSize: 11),
                ),
              ],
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
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('キャンセル'),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: accentColor),
          onPressed: _isSaving ? null : _submit,
          icon: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(widget.isDeposit ? Icons.add : Icons.remove),
          label: const Text('実行する'),
        ),
      ],
    );
  }
}
