import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

class EpinephrineReminderDialog extends StatefulWidget {
  const EpinephrineReminderDialog({
    super.key,
    required this.nextDoseCount,
    required this.lastDose,
    this.onReminderSound,
  });

  final int nextDoseCount;
  final double lastDose;
  final Future<void> Function()? onReminderSound;

  @override
  State<EpinephrineReminderDialog> createState() =>
      _EpinephrineReminderDialogState();
}

class _EpinephrineReminderDialogState extends State<EpinephrineReminderDialog> {
  late final TextEditingController _dosageController;
  Timer? _soundTimer;
  AudioPlayer? _audioPlayer;
  String? _error;

  Future<void> _playReminderSound() => widget.onReminderSound!.call();

  @override
  void initState() {
    super.initState();
    _dosageController = TextEditingController(
      text: _formatDosage(widget.lastDose),
    );
    if (widget.onReminderSound == null) {
      unawaited(_startAlarm());
    } else {
      unawaited(_playReminderSound());
      _soundTimer = Timer.periodic(
        const Duration(seconds: 2),
        (_) => unawaited(_playReminderSound()),
      );
    }
  }

  @override
  void dispose() {
    _soundTimer?.cancel();
    unawaited(_stopAlarm());
    _dosageController.dispose();
    super.dispose();
  }

  Future<void> _startAlarm() async {
    final player = AudioPlayer();
    _audioPlayer = player;
    await player.setAudioContext(AudioContextConfig().build());
    await player.setReleaseMode(ReleaseMode.loop);
    await player.play(AssetSource('sounds/epinephrine_alarm.wav'));
  }

  Future<void> _stopAlarm() async {
    final player = _audioPlayer;
    _audioPlayer = null;
    if (player == null) return;
    await player.stop();
    await player.dispose();
  }

  void _confirm() {
    final dosage = double.tryParse(_dosageController.text);
    if (dosage == null || dosage <= 0) {
      setState(() => _error = '請輸入大於 0 的劑量');
      return;
    }
    Navigator.of(context).pop(<String, dynamic>{'dosage': dosage});
  }

  void _setDosage(double dosage) {
    _dosageController.text = _formatDosage(dosage);
    setState(() => _error = null);
  }

  String _formatDosage(double dosage) => dosage == dosage.roundToDouble()
      ? dosage.toInt().toString()
      : dosage.toString();

  @override
  Widget build(BuildContext context) => AlertDialog(
    key: const ValueKey('epinephrine-reminder-dialog'),
    title: const Text('Epinephrine 給藥提醒'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('距上次給藥已達設定間隔，請評估是否給予第 ${widget.nextDoseCount} 次。'),
        const SizedBox(height: 20),
        const Text('本次給藥劑量'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('epinephrine-reminder-dosage'),
                controller: _dosageController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() => _error = null),
                decoration: InputDecoration(
                  suffixText: 'amp',
                  errorText: _error,
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final dosage in [0.5, 1.0, 2.0])
              ActionChip(
                key: ValueKey('epinephrine-dose-${_formatDosage(dosage)}'),
                label: Text('${_formatDosage(dosage)} amp'),
                onPressed: () => _setDosage(dosage),
              ),
          ],
        ),
      ],
    ),
    actions: [
      TextButton(
        key: const ValueKey('epinephrine-reminder-stop'),
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('停止給藥'),
      ),
      FilledButton(
        key: const ValueKey('epinephrine-reminder-confirm'),
        onPressed: _confirm,
        child: const Text('確認給藥（重新計時）'),
      ),
    ],
  );
}
