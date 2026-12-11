import 'package:flutter/material.dart';

class TreatmentValueDialog extends StatefulWidget {
  const TreatmentValueDialog({super.key, required this.treatment});

  final String treatment;

  @override
  State<TreatmentValueDialog> createState() => _TreatmentValueDialogState();
}

class _TreatmentValueDialogState extends State<TreatmentValueDialog> {
  final _controllers = <String, TextEditingController>{};

  @override
  void initState() {
    super.initState();
    for (final key in _fieldKeys) {
      _controllers[key] = TextEditingController();
    }
  }

  List<String> get _fieldKeys => switch (widget.treatment) {
    '同步電擊' || '去顫電擊' => const ['energy', 'times'],
    'Endo' => const ['tubeSize', 'fixationLength'],
    'IV Fluid' => const ['volume'],
    _ => const [],
  };

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final dialogWidth = screenWidth < 960 ? screenWidth * 0.92 : 880.0;
    final parts = _buildParts();

    return Dialog(
      backgroundColor: const Color(0xFFEFE8F1),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: SizedBox(
        width: dialogWidth,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('請輸入數值', style: TextStyle(fontSize: 24)),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: FittedBox(
                  key: const ValueKey('treatment-value-row'),
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var index = 0; index < parts.length; index++) ...[
                        if (index > 0) const SizedBox(width: 8),
                        parts[index],
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    key: const ValueKey('treatment-value-cancel'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    key: const ValueKey('treatment-value-confirm'),
                    onPressed: () => Navigator.of(context).pop({
                      for (final entry in _controllers.entries)
                        entry.key: entry.value.text.trim(),
                    }),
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

  List<Widget> _buildParts() {
    switch (widget.treatment) {
      case '同步電擊':
      case '去顫電擊':
        return [
          Text(widget.treatment),
          _input('energy'),
          const Text('焦耳'),
          _input('times'),
          const Text('次'),
        ];
      case 'Endo':
        return [
          const Text('放置'),
          _input('tubeSize'),
          const Text('mm 氣管內管，固定'),
          _input('fixationLength'),
          const Text('cm，予氧氣 Ambu Bagging'),
        ];
      case 'IV Fluid':
        return [const Text('建立輸液'), _input('volume'), const Text('ML')];
      default:
        return [];
    }
  }

  Widget _input(String key) {
    return SizedBox(
      width: 76,
      child: TextField(
        key: ValueKey('treatment-value-$key'),
        controller: _controllers[key],
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textAlign: TextAlign.center,
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(vertical: 6),
        ),
      ),
    );
  }
}
