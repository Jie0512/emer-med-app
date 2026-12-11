import 'package:flutter/material.dart';

class VitalSignsDialog extends StatefulWidget {
  const VitalSignsDialog({super.key});

  @override
  State<VitalSignsDialog> createState() => _VitalSignsDialogState();
}

class _VitalSignsDialogState extends State<VitalSignsDialog> {
  static const _background = Color(0xFFEFE8F1);
  static const _accent = Color(0xFF7055A8);

  final _heartRateController = TextEditingController();
  final _systolicController = TextEditingController();
  final _diastolicController = TextEditingController();
  var _heartRateUndetectable = false;
  var _bloodPressureUndetectable = false;

  @override
  void dispose() {
    _heartRateController.dispose();
    _systolicController.dispose();
    _diastolicController.dispose();
    super.dispose();
  }

  void _confirm() {
    final heartRate = _heartRateUndetectable
        ? '測不到'
        : _heartRateController.text.trim();
    final bloodPressure = _bloodPressureUndetectable
        ? '測不到'
        : '${_systolicController.text.trim()}/${_diastolicController.text.trim()}';

    Navigator.of(context).pop(<String, dynamic>{
      'heartRate': heartRate.isEmpty ? null : heartRate,
      'bloodPressure': bloodPressure == '/' ? null : bloodPressure,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: _background,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '新增血壓心跳紀錄',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 28),
              _buildRow(
                label: '心跳：',
                undetectable: _heartRateUndetectable,
                onUndetectableChanged: (value) =>
                    setState(() => _heartRateUndetectable = value),
                controller: _heartRateController,
                trailing: '次/分',
                firstRadioKey: const ValueKey('heart-rate-undetectable'),
                secondRadioKey: const ValueKey('heart-rate-enter-value'),
                inputKey: const ValueKey('heart-rate-value'),
              ),
              const SizedBox(height: 24),
              _buildRow(
                label: '血壓：',
                undetectable: _bloodPressureUndetectable,
                onUndetectableChanged: (value) =>
                    setState(() => _bloodPressureUndetectable = value),
                controller: _systolicController,
                trailing: 'mmHg',
                firstRadioKey: const ValueKey('blood-pressure-undetectable'),
                secondRadioKey: const ValueKey('blood-pressure-enter-value'),
                inputKey: const ValueKey('blood-pressure-systolic'),
                secondController: _diastolicController,
                secondInputKey: const ValueKey('blood-pressure-diastolic'),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    key: const ValueKey('vital-signs-cancel'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    key: const ValueKey('vital-signs-confirm'),
                    onPressed: _confirm,
                    child: const Text('確定'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow({
    required String label,
    required bool undetectable,
    required ValueChanged<bool> onUndetectableChanged,
    required TextEditingController controller,
    required String trailing,
    required Key firstRadioKey,
    required Key secondRadioKey,
    required Key inputKey,
    TextEditingController? secondController,
    Key? secondInputKey,
  }) {
    return RadioGroup<bool>(
      groupValue: undetectable,
      onChanged: (value) => onUndetectableChanged(value ?? false),
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontSize: 16)),
          Radio<bool>(key: firstRadioKey, value: true, activeColor: _accent),
          const Flexible(child: Text('測不到')),
          Radio<bool>(key: secondRadioKey, value: false, activeColor: _accent),
          Expanded(
            child: IgnorePointer(
              ignoring: undetectable,
              child: Opacity(
                opacity: undetectable ? 0.45 : 1,
                child: Row(
                  children: [
                    Expanded(child: _valueInput(controller, inputKey)),
                    if (secondController != null) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Text('/'),
                      ),
                      Expanded(
                        child: _valueInput(secondController, secondInputKey!),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(trailing, style: const TextStyle(fontSize: 16)),
        ],
      ),
    );
  }

  Widget _valueInput(TextEditingController controller, Key key) {
    return TextField(
      key: key,
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textAlign: TextAlign.center,
      decoration: const InputDecoration(
        isDense: true,
        contentPadding: EdgeInsets.symmetric(vertical: 6),
      ),
    );
  }
}
