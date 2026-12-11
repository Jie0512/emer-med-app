import 'package:flutter/material.dart';

class EmergencyEndDialog extends StatefulWidget {
  const EmergencyEndDialog({super.key});

  @override
  State<EmergencyEndDialog> createState() => _EmergencyEndDialogState();
}

class _EmergencyEndDialogState extends State<EmergencyEndDialog> {
  static const _accent = Color(0xFF7055A8);
  static const _rhythms = [
    'sinus rhythm',
    'VT',
    'Pulseless VT',
    'VF',
    'AF',
    'PSVT',
    'AV block',
    'PEA',
    'Asystole',
    'Bradycardia',
    'Tachycardia',
    '其他',
  ];
  static const _destinations = [
    '留原病房',
    'ICU',
    'CCU',
    'ICU2',
    'RICU',
    'SICU',
    'PICU',
    'NICU',
    'TNCU',
  ];

  final _breathingController = TextEditingController();
  final _spo2Controller = TextEditingController();
  final _heartRateController = TextEditingController();
  final _systolicController = TextEditingController();
  final _diastolicController = TextEditingController();

  bool _hasPulse = false;
  bool _breathingUndetectable = true;
  bool _spo2Undetectable = true;
  bool _heartRateUndetectable = true;
  bool _bloodPressureUndetectable = true;
  String? _rhythm;
  String _destination = '留原病房';

  @override
  void dispose() {
    _breathingController.dispose();
    _spo2Controller.dispose();
    _heartRateController.dispose();
    _systolicController.dispose();
    _diastolicController.dispose();
    super.dispose();
  }

  void _confirm() {
    final systolic = _systolicController.text.trim();
    final diastolic = _diastolicController.text.trim();
    Navigator.of(context).pop(<String, dynamic>{
      'hasPulse': _hasPulse ? 1 : 0,
      'heartbeat': _rhythm,
      'breathe': _measurement(
        _breathingUndetectable,
        _breathingController.text,
      ),
      'spo2': _measurement(_spo2Undetectable, _spo2Controller.text),
      'heartRate': _measurement(
        _heartRateUndetectable,
        _heartRateController.text,
      ),
      'bloodPressure': _bloodPressureUndetectable
          ? '測不到'
          : systolic.isEmpty && diastolic.isEmpty
          ? null
          : '$systolic/$diastolic',
      'destination': _destination,
    });
  }

  String? _measurement(bool undetectable, String value) => undetectable
      ? '測不到'
      : value.trim().isEmpty
      ? null
      : value.trim();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFFEFE8F1),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700, maxHeight: 760),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '輸入結束情況',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 12),
              _buildPulseRow(),
              const SizedBox(height: 4),
              const Text('心律', style: TextStyle(fontSize: 14)),
              DropdownButtonFormField<String>(
                key: const ValueKey('end-monitor-rhythm'),
                initialValue: _rhythm,
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 8),
                ),
                items: [
                  for (final rhythm in _rhythms)
                    DropdownMenuItem(value: rhythm, child: Text(rhythm)),
                ],
                onChanged: (value) => setState(() => _rhythm = value),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _buildMeasurementRow(
                        keyPrefix: 'end-breathing',
                        label: '呼吸：',
                        undetectable: _breathingUndetectable,
                        onUndetectableChanged: (value) =>
                            setState(() => _breathingUndetectable = value),
                        controller: _breathingController,
                        trailing: '次/分',
                      ),
                      _buildMeasurementRow(
                        keyPrefix: 'end-spo2',
                        label: 'SPO2：',
                        undetectable: _spo2Undetectable,
                        onUndetectableChanged: (value) =>
                            setState(() => _spo2Undetectable = value),
                        controller: _spo2Controller,
                        trailing: '%',
                      ),
                      _buildMeasurementRow(
                        keyPrefix: 'end-heart-rate',
                        label: '心跳：',
                        undetectable: _heartRateUndetectable,
                        onUndetectableChanged: (value) =>
                            setState(() => _heartRateUndetectable = value),
                        controller: _heartRateController,
                        trailing: '次/分',
                      ),
                      _buildBloodPressureRow(),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text('急救後去處', style: TextStyle(fontSize: 14)),
              DropdownButtonFormField<String>(
                key: const ValueKey('emergency-destination'),
                initialValue: _destination,
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 8),
                ),
                items: [
                  for (final destination in _destinations)
                    DropdownMenuItem(
                      value: destination,
                      child: Text(destination),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _destination = value);
                },
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    key: const ValueKey('outcome-assessment-cancel'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    key: const ValueKey('outcome-assessment-confirm'),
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

  Widget _buildPulseRow() {
    return Row(
      children: [
        const Text('脈搏跳動：'),
        _radio(
          key: const ValueKey('end-pulse-present'),
          value: true,
          groupValue: _hasPulse,
          onChanged: (value) => setState(() => _hasPulse = value),
        ),
        const Text('有'),
        _radio(
          key: const ValueKey('end-pulse-absent'),
          value: false,
          groupValue: _hasPulse,
          onChanged: (value) => setState(() => _hasPulse = value),
        ),
        const Text('無'),
      ],
    );
  }

  Widget _buildMeasurementRow({
    required String keyPrefix,
    required String label,
    required bool undetectable,
    required ValueChanged<bool> onUndetectableChanged,
    required TextEditingController controller,
    required String trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          SizedBox(width: 76, child: Text(label)),
          _radio(
            key: ValueKey('$keyPrefix-undetectable'),
            value: true,
            groupValue: undetectable,
            onChanged: onUndetectableChanged,
          ),
          const Text('測不到'),
          _radio(
            key: ValueKey('$keyPrefix-measurable'),
            value: false,
            groupValue: undetectable,
            onChanged: onUndetectableChanged,
          ),
          const Text('可測'),
          Expanded(
            child: IgnorePointer(
              ignoring: undetectable,
              child: Opacity(
                opacity: undetectable ? 0.45 : 1,
                child: _input(controller, ValueKey('$keyPrefix-value')),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(trailing),
        ],
      ),
    );
  }

  Widget _buildBloodPressureRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          const SizedBox(width: 76, child: Text('血壓：')),
          _radio(
            key: const ValueKey('end-blood-pressure-undetectable'),
            value: true,
            groupValue: _bloodPressureUndetectable,
            onChanged: (value) =>
                setState(() => _bloodPressureUndetectable = value),
          ),
          const Text('測不到'),
          _radio(
            key: const ValueKey('end-blood-pressure-measurable'),
            value: false,
            groupValue: _bloodPressureUndetectable,
            onChanged: (value) =>
                setState(() => _bloodPressureUndetectable = value),
          ),
          const Text('可測'),
          Expanded(
            child: IgnorePointer(
              ignoring: _bloodPressureUndetectable,
              child: Opacity(
                opacity: _bloodPressureUndetectable ? 0.45 : 1,
                child: Row(
                  children: [
                    Expanded(
                      child: _input(
                        _systolicController,
                        const ValueKey('end-blood-pressure-systolic'),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Text('/'),
                    ),
                    Expanded(
                      child: _input(
                        _diastolicController,
                        const ValueKey('end-blood-pressure-diastolic'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Text('mmHg'),
        ],
      ),
    );
  }

  Widget _radio({
    required Key key,
    required bool value,
    required bool groupValue,
    required ValueChanged<bool> onChanged,
  }) {
    return RadioGroup<bool>(
      groupValue: groupValue,
      onChanged: (selected) => onChanged(selected ?? value),
      child: Radio<bool>(
        key: key,
        value: value,
        activeColor: _accent,
        visualDensity: const VisualDensity(horizontal: -3, vertical: -3),
      ),
    );
  }

  Widget _input(TextEditingController controller, Key key) {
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
