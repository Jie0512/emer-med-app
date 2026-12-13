import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../models/emergency_action_config.dart';

class CustomMedicationActionDialog extends StatefulWidget {
  const CustomMedicationActionDialog({super.key});

  @override
  State<CustomMedicationActionDialog> createState() =>
      _CustomMedicationActionDialogState();
}

class _CustomMedicationActionDialogState
    extends State<CustomMedicationActionDialog> {
  static const _colors = [
    0xFFFFFFFF,
    0xFFD9D9D9,
    0xFFFFCDD2,
    0xFFFFE0B2,
    0xFFFFF9C4,
    0xFFC8E6C9,
    0xFFB2DFDB,
    0xFFBBDEFB,
    0xFFD1C4E9,
    0xFF000000,
  ];

  final _nameController = TextEditingController();
  final _unitController = TextEditingController(text: 'amp');
  var _priority = 100;
  var _textColor = emergencyActionDefaultTextColor;
  var _backgroundColor = emergencyActionDefaultBackgroundColor;
  var _countdownEnabled = true;
  var _countdownSeconds = 3 * 60;

  @override
  void dispose() {
    _nameController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  Future<void> _chooseCountdownTime() async {
    var selectedDuration = Duration(seconds: _countdownSeconds);
    final selected = await showDialog<Duration>(
      context: context,
      builder: (context) => Dialog(
        child: SizedBox(
          width: 350,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '設定計時器時間',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 180,
                  child: CupertinoTimerPicker(
                    key: const ValueKey('medication-countdown-duration-picker'),
                    mode: CupertinoTimerPickerMode.hms,
                    initialTimerDuration: selectedDuration,
                    onTimerDurationChanged: (duration) {
                      selectedDuration = duration;
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      key: const ValueKey('medication-countdown-cancel'),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('取消'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      key: const ValueKey('medication-countdown-confirm'),
                      onPressed: () =>
                          Navigator.of(context).pop(selectedDuration),
                      child: const Text('設定'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (selected == null || !mounted) return;
    final seconds = selected.inSeconds;
    if (seconds <= 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('計時器時間必須大於 0')));
      return;
    }
    setState(() => _countdownSeconds = seconds);
  }

  String get _formattedCountdown {
    final hours = (_countdownSeconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((_countdownSeconds % 3600) ~/ 60).toString().padLeft(
      2,
      '0',
    );
    final seconds = (_countdownSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  Future<int?> _chooseColor(int selectedColor) => showDialog<int>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('選擇顏色'),
      content: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final color in _colors)
            InkWell(
              key: ValueKey('medication-color-${color.toRadixString(16)}'),
              onTap: () => Navigator.of(context).pop(color),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Color(color),
                  border: Border.all(
                    color: selectedColor == color
                        ? Theme.of(context).colorScheme.primary
                        : const Color(0xFF999999),
                    width: selectedColor == color ? 3 : 1,
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
        ],
      ),
    ),
  );

  Future<void> _setColor({required bool text}) async {
    final selected = await _chooseColor(text ? _textColor : _backgroundColor);
    if (selected == null || !mounted) return;
    setState(() {
      if (text) {
        _textColor = selected;
      } else {
        _backgroundColor = selected;
      }
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    key: const ValueKey('custom-medication-action-dialog'),
    backgroundColor: const Color(0xFFEFE8F1),
    title: const Text('新增藥物'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const ValueKey('medication-action-name'),
            controller: _nameController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: '藥物名稱'),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('medication-action-unit'),
            controller: _unitController,
            decoration: const InputDecoration(labelText: '單位'),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('medication-action-priority'),
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: '紀錄的優先順序',
              hintText: '100',
            ),
            onChanged: (value) => _priority = int.tryParse(value) ?? 100,
          ),
          _ColorSetting(
            label: '文字顏色',
            color: _textColor,
            onTap: () => _setColor(text: true),
          ),
          _ColorSetting(
            label: '背景顏色',
            color: _backgroundColor,
            onTap: () => _setColor(text: false),
          ),
          CheckboxListTile(
            key: const ValueKey('medication-action-countdown-enabled'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('啟用倒數'),
            value: _countdownEnabled,
            onChanged: (enabled) {
              if (enabled != null) {
                setState(() => _countdownEnabled = enabled);
              }
            },
          ),
          ListTile(
            key: const ValueKey('medication-action-countdown-time'),
            contentPadding: EdgeInsets.zero,
            enabled: _countdownEnabled,
            leading: const Icon(Icons.timer),
            title: const Text('計時器時間'),
            subtitle: Text(_formattedCountdown),
            onTap: _countdownEnabled ? _chooseCountdownTime : null,
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        key: const ValueKey('medication-action-cancel'),
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('取消'),
      ),
      FilledButton(
        key: const ValueKey('medication-action-save'),
        onPressed: _nameController.text.trim().isEmpty
            ? null
            : () => Navigator.of(context).pop(
                MedicationAction(
                  name: _nameController.text.trim(),
                  priority: _priority,
                  unit: _unitController.text.trim().isEmpty
                      ? 'amp'
                      : _unitController.text.trim(),
                  countdownEnabled: _countdownEnabled,
                  countdownSeconds: _countdownSeconds,
                  textColor: _textColor,
                  backgroundColor: _backgroundColor,
                ),
              ),
        child: const Text('新增'),
      ),
    ],
  );
}

class _ColorSetting extends StatelessWidget {
  const _ColorSetting({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final int color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text('$label：'),
      const SizedBox(width: 8),
      InkWell(
        onTap: onTap,
        child: Container(
          key: ValueKey('medication-selected-color-$label'),
          width: 36,
          height: 36,
          margin: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: Color(color),
            border: Border.all(color: const Color(0xFF999999)),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      ),
    ],
  );
}
