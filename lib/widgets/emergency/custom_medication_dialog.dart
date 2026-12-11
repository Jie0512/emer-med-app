import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CustomMedicationDialog extends StatefulWidget {
  const CustomMedicationDialog({super.key});

  @override
  State<CustomMedicationDialog> createState() => _CustomMedicationDialogState();
}

class _CustomMedicationDialogState extends State<CustomMedicationDialog> {
  final _nameController = TextEditingController();
  final _dosageController = TextEditingController();
  final _unitController = TextEditingController(text: 'amp');
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  void _confirm() {
    final name = _nameController.text.trim();
    final dosage = double.tryParse(_dosageController.text.trim());
    if (name.isEmpty) {
      setState(() => _error = '請輸入藥物名稱');
      return;
    }
    if (dosage == null || dosage <= 0) {
      setState(() => _error = '請輸入大於 0 的劑量');
      return;
    }

    Navigator.of(context).pop(<String, dynamic>{
      'name': name,
      'dosage': dosage,
      'unit': _unitController.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      key: const ValueKey('custom-medication-dialog'),
      backgroundColor: const Color(0xFFEFE8F1),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '其他（請手動輸入）',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 18),
              TextField(
                key: const ValueKey('custom-medication-name'),
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: '藥物名稱 *',
                  isDense: true,
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 20),
              TextField(
                key: const ValueKey('custom-medication-dosage'),
                controller: _dosageController,
                decoration: const InputDecoration(
                  labelText: '劑量 *',
                  isDense: true,
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                ],
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              TextField(
                key: const ValueKey('custom-medication-unit'),
                controller: _unitController,
                decoration: const InputDecoration(
                  labelText: '單位',
                  isDense: true,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    key: const ValueKey('custom-medication-cancel'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    key: const ValueKey('custom-medication-confirm'),
                    onPressed: _confirm,
                    child: const Text('確認'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
