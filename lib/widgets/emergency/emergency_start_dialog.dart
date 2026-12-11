import 'package:flutter/material.dart';

class EmergencyStartDialog extends StatefulWidget {
  const EmergencyStartDialog({super.key});

  @override
  State<EmergencyStartDialog> createState() => _EmergencyStartDialogState();
}

class _EmergencyStartDialogState extends State<EmergencyStartDialog> {
  static const _background = Color(0xFFEFE8F1);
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

  final _breathingController = TextEditingController();
  final _spo2Controller = TextEditingController();
  final _heartRateController = TextEditingController();
  final _systolicController = TextEditingController();
  final _diastolicController = TextEditingController();
  final _leftPupilSizeController = TextEditingController(text: '2');
  final _rightPupilSizeController = TextEditingController(text: '2');

  String _eye = '1';
  String _verbal = '1';
  String _motor = '1';
  String _leftPupilResponse = '+';
  String _rightPupilResponse = '+';
  String? _rhythm;
  bool _breathingUndetectable = true;
  bool _spo2Undetectable = true;
  bool _heartRateUndetectable = true;
  bool _bloodPressureUndetectable = true;
  bool _hasPulse = false;

  @override
  void dispose() {
    _breathingController.dispose();
    _spo2Controller.dispose();
    _heartRateController.dispose();
    _systolicController.dispose();
    _diastolicController.dispose();
    _leftPupilSizeController.dispose();
    _rightPupilSizeController.dispose();
    super.dispose();
  }

  void _confirm() {
    final systolic = _systolicController.text.trim();
    final diastolic = _diastolicController.text.trim();
    Navigator.of(context).pop(<String, dynamic>{
      'gcs': 'E$_eye V$_verbal M$_motor',
      'pupilSize':
          '左${_leftPupilSizeController.text.trim()} mm $_leftPupilResponse，右${_rightPupilSizeController.text.trim()} mm $_rightPupilResponse',
      'breathe': _breathingUndetectable
          ? '測不到'
          : _breathingController.text.trim(),
      'spo2': _spo2Undetectable ? '測不到' : _spo2Controller.text.trim(),
      'heartRate': _heartRateUndetectable
          ? '測不到'
          : _heartRateController.text.trim(),
      'bloodPressure': _bloodPressureUndetectable
          ? '測不到'
          : '$systolic/$diastolic',
      'hasPulse': _hasPulse ? 1 : 0,
      'heartbeat': _rhythm,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: _background,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820, maxHeight: 760),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '急救開始情形',
                key: ValueKey('emergency-start-dialog-title'),
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _buildGcsRow(),
                      const SizedBox(height: 14),
                      _buildPupilRow(),
                      const SizedBox(height: 12),
                      _buildMeasurementRow(
                        keyPrefix: 'breathing',
                        label: '呼吸：',
                        undetectable: _breathingUndetectable,
                        onUndetectableChanged: (value) =>
                            setState(() => _breathingUndetectable = value),
                        controller: _breathingController,
                        trailing: '次/分',
                      ),
                      _buildMeasurementRow(
                        keyPrefix: 'spo2',
                        label: 'SPO2：',
                        undetectable: _spo2Undetectable,
                        onUndetectableChanged: (value) =>
                            setState(() => _spo2Undetectable = value),
                        controller: _spo2Controller,
                        trailing: '%',
                      ),
                      _buildMeasurementRow(
                        keyPrefix: 'initial-heart-rate',
                        label: '最初心跳：',
                        undetectable: _heartRateUndetectable,
                        onUndetectableChanged: (value) =>
                            setState(() => _heartRateUndetectable = value),
                        controller: _heartRateController,
                        trailing: '次/分',
                      ),
                      _buildBloodPressureRow(),
                      _buildPulseRow(),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '監視器第一次心律',
                          style: TextStyle(
                            color: Colors.blueGrey.shade700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      DropdownButtonFormField<String>(
                        key: const ValueKey('first-monitor-rhythm'),
                        initialValue: _rhythm,
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 8),
                        ),
                        items: [
                          for (final rhythm in _rhythms)
                            DropdownMenuItem(
                              value: rhythm,
                              child: Text(rhythm),
                            ),
                        ],
                        onChanged: (value) => setState(() => _rhythm = value),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    key: const ValueKey('emergency-start-cancel'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    key: const ValueKey('emergency-start-confirm'),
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

  Widget _buildGcsRow() {
    return Row(
      children: [
        const Text('GCS：'),
        const Text('E'),
        _dropdown(
          key: const ValueKey('gcs-eye'),
          value: _eye,
          values: const ['1', '2', '3', '4', 'C'],
          onChanged: (value) => setState(() => _eye = value),
        ),
        const SizedBox(width: 8),
        const Text('V'),
        _dropdown(
          key: const ValueKey('gcs-verbal'),
          value: _verbal,
          values: const ['1', '2', '3', '4', '5', 'T', 'E', 'A'],
          onChanged: (value) => setState(() => _verbal = value),
        ),
        const SizedBox(width: 8),
        const Text('M'),
        _dropdown(
          key: const ValueKey('gcs-motor'),
          value: _motor,
          values: const ['1', '2', '3', '4', '5', '6'],
          onChanged: (value) => setState(() => _motor = value),
        ),
      ],
    );
  }

  Widget _buildPupilRow() {
    return Row(
      children: [
        const Text('pupil size：'),
        const Text('左'),
        _pupilSizeInput(
          const ValueKey('left-pupil-size'),
          _leftPupilSizeController,
        ),
        const Text('mm'),
        _pupilResponseDropdown(
          const ValueKey('left-pupil-response'),
          _leftPupilResponse,
          (value) => setState(() => _leftPupilResponse = value),
        ),
        const SizedBox(width: 8),
        const Text('右'),
        _pupilSizeInput(
          const ValueKey('right-pupil-size'),
          _rightPupilSizeController,
        ),
        const Text('mm'),
        _pupilResponseDropdown(
          const ValueKey('right-pupil-response'),
          _rightPupilResponse,
          (value) => setState(() => _rightPupilResponse = value),
        ),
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
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(width: 106, child: Text(label)),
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
    return Row(
      children: [
        const SizedBox(width: 106, child: Text('最初血壓：')),
        _radio(
          key: const ValueKey('blood-pressure-undetectable'),
          value: true,
          groupValue: _bloodPressureUndetectable,
          onChanged: (value) =>
              setState(() => _bloodPressureUndetectable = value),
        ),
        const Text('測不到'),
        _radio(
          key: const ValueKey('blood-pressure-measurable'),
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
                      const ValueKey('blood-pressure-systolic'),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4),
                    child: Text('/'),
                  ),
                  Expanded(
                    child: _input(
                      _diastolicController,
                      const ValueKey('blood-pressure-diastolic'),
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
    );
  }

  Widget _buildPulseRow() {
    return Row(
      children: [
        const SizedBox(width: 106, child: Text('脈搏跳動：')),
        _radio(
          key: const ValueKey('pulse-present'),
          value: true,
          groupValue: _hasPulse,
          onChanged: (value) => setState(() => _hasPulse = value),
        ),
        const Text('有'),
        _radio(
          key: const ValueKey('pulse-absent'),
          value: false,
          groupValue: _hasPulse,
          onChanged: (value) => setState(() => _hasPulse = value),
        ),
        const Text('無'),
      ],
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

  Widget _dropdown({
    required Key key,
    required String value,
    required List<String> values,
    required ValueChanged<String> onChanged,
  }) {
    return DropdownButton<String>(
      key: key,
      value: value,
      underline: const SizedBox(height: 1),
      items: [
        for (final option in values)
          DropdownMenuItem(value: option, child: Text(option)),
      ],
      onChanged: (selected) {
        if (selected != null) onChanged(selected);
      },
    );
  }

  Widget _pupilSizeInput(Key key, TextEditingController controller) {
    return SizedBox(width: 52, child: _input(controller, key));
  }

  Widget _pupilResponseDropdown(
    Key key,
    String value,
    ValueChanged<String> onChanged,
  ) {
    return _dropdown(
      key: key,
      value: value,
      values: const ['+', '-', '±'],
      onChanged: onChanged,
    );
  }
}
