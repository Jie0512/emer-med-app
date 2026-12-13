import 'package:flutter/material.dart';

class MedicationDosageDialog extends StatefulWidget {
  const MedicationDosageDialog({
    super.key,
    required this.medicationName,
    this.initialDosage = '1',
    this.unit = 'amp',
  });

  final String medicationName;
  final String initialDosage;
  final String unit;

  @override
  State<MedicationDosageDialog> createState() => _MedicationDosageDialogState();
}

class _MedicationDosageDialogState extends State<MedicationDosageDialog> {
  static const _background = Color(0xFFEFE8F1);
  static const _keyColor = Color(0xFFFAF7FC);
  static const _accent = Color(0xFF7055A8);

  late String _dosage;
  var _isInitialValue = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _dosage = widget.initialDosage;
  }

  void _append(String value) {
    setState(() {
      if (_isInitialValue) {
        _dosage = value == '.' ? '0.' : value;
        _isInitialValue = false;
      } else if (value != '.' || !_dosage.contains('.')) {
        _dosage += value;
      }
      _error = null;
    });
  }

  void _backspace() {
    setState(() {
      _dosage = _dosage.isEmpty ? '' : _dosage.substring(0, _dosage.length - 1);
      _isInitialValue = false;
      _error = null;
    });
  }

  void _confirm() {
    final dosage = double.tryParse(_dosage);
    if (dosage == null || dosage <= 0) {
      setState(() => _error = '請輸入大於 0 的劑量');
      return;
    }
    Navigator.of(
      context,
    ).pop(<String, dynamic>{'dosage': dosage, 'unit': widget.unit});
  }

  @override
  Widget build(BuildContext context) {
    final keys = <String>[
      '1',
      '2',
      '3',
      '4',
      '5',
      '6',
      '7',
      '8',
      '9',
      '.',
      '0',
    ];
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;

    return Dialog(
      key: const ValueKey('medication-dosage-dialog'),
      backgroundColor: _background,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 900, maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(
                '藥物: ${widget.medicationName}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 26),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('劑量：', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: 14),
                  Container(
                    width: 120,
                    padding: const EdgeInsets.only(bottom: 6),
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Color(0xFF55515A), width: 2),
                      ),
                    ),
                    child: Text(
                      _dosage,
                      key: const ValueKey('medication-dosage-value'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 20),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text(widget.unit, style: const TextStyle(fontSize: 20)),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 24),
              Expanded(
                child: GridView.count(
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 4.2,
                  children: [
                    for (final key in keys)
                      _keyButton(
                        label: key,
                        key: ValueKey('medication-key-$key'),
                        onPressed: () => _append(key),
                      ),
                    _keyButton(
                      label: '⌫',
                      key: const ValueKey('medication-key-backspace'),
                      onPressed: _backspace,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Spacer(),
                  Expanded(
                    child: _actionButton(
                      label: '取消',
                      key: const ValueKey('medication-cancel'),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _actionButton(
                      label: '確認',
                      key: const ValueKey('medication-confirm'),
                      onPressed: _confirm,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _keyButton({
    required String label,
    required Key key,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton(
      key: key,
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: _keyColor,
        foregroundColor: _accent,
        elevation: 1,
        shape: const RoundedRectangleBorder(),
        padding: EdgeInsets.zero,
      ),
      child: label == '⌫'
          ? const Icon(Icons.backspace, size: 26)
          : Text(label, style: const TextStyle(fontSize: 26)),
    );
  }

  Widget _actionButton({
    required String label,
    required Key key,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 54,
      child: ElevatedButton(
        key: key,
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _keyColor,
          foregroundColor: _accent,
          elevation: 1,
          shape: const RoundedRectangleBorder(),
        ),
        child: Text(label, style: const TextStyle(fontSize: 18)),
      ),
    );
  }
}
