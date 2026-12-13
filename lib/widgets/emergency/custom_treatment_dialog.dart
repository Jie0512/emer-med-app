import 'package:flutter/material.dart';

import '../../models/emergency_action_config.dart';

class CustomTreatmentDialog extends StatefulWidget {
  const CustomTreatmentDialog({super.key});

  @override
  State<CustomTreatmentDialog> createState() => _CustomTreatmentDialogState();
}

class _CustomTreatmentDialogState extends State<CustomTreatmentDialog> {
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
  final _templateController = TextEditingController();
  final _priorityController = TextEditingController(text: '100');
  var _textColor = emergencyActionDefaultTextColor;
  var _backgroundColor = emergencyActionDefaultBackgroundColor;

  bool get _isValid =>
      _nameController.text.trim().isNotEmpty &&
      _templateController.text.trim().isNotEmpty &&
      int.tryParse(_priorityController.text.trim()) != null;

  @override
  void dispose() {
    _nameController.dispose();
    _templateController.dispose();
    _priorityController.dispose();
    super.dispose();
  }

  Future<void> _insertPrompt() async {
    var prompt = '';
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('請輸入提示文字'),
        content: TextField(
          key: const ValueKey('treatment-prompt-text'),
          autofocus: true,
          decoration: const InputDecoration(
            hintText: '例如 次數、焦耳',
            border: UnderlineInputBorder(),
          ),
          onChanged: (value) => prompt = value,
          onSubmitted: (value) => Navigator.of(context).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            key: const ValueKey('treatment-prompt-insert'),
            onPressed: () => Navigator.of(context).pop(prompt),
            child: const Text('插入'),
          ),
        ],
      ),
    );
    final text = result?.trim();
    if (text == null || text.isEmpty || !mounted) return;

    final value = _templateController.value;
    final selection = value.selection.isValid
        ? value.selection
        : TextSelection.collapsed(offset: value.text.length);
    final inserted = '{$text}';
    _templateController.value = value
        .replaced(selection, inserted)
        .copyWith(
          selection: TextSelection.collapsed(
            offset: selection.start + inserted.length,
          ),
        );
    setState(() {});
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
              key: ValueKey('treatment-color-${color.toRadixString(16)}'),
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
    final currentColor = text ? _textColor : _backgroundColor;
    final color = await _chooseColor(currentColor);
    if (color == null || !mounted) return;
    setState(() {
      if (text) {
        _textColor = color;
      } else {
        _backgroundColor = color;
      }
    });
  }

  void _save() {
    if (!_isValid) {
      setState(() {});
      return;
    }
    Navigator.of(context).pop(
      TreatmentAction(
        name: _nameController.text.trim(),
        recordTemplate: _templateController.text.trim(),
        priority: int.parse(_priorityController.text.trim()),
        textColor: _textColor,
        backgroundColor: _backgroundColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;
    return Dialog(
      key: const ValueKey('custom-treatment-dialog'),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 760, maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('新增處置', style: TextStyle(fontSize: 24)),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        key: const ValueKey('treatment-name'),
                        controller: _nameController,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(labelText: '名稱'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const ValueKey('treatment-template'),
                        controller: _templateController,
                        onChanged: (_) => setState(() {}),
                        minLines: 3,
                        maxLines: 5,
                        decoration: const InputDecoration(
                          labelText: '操作記錄範本',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        '範例：同步電擊{次數}次，共{焦耳}焦耳',
                        style: TextStyle(color: Color(0xFF666666)),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: OutlinedButton.icon(
                          key: const ValueKey('treatment-insert-prompt'),
                          onPressed: _insertPrompt,
                          icon: const Icon(Icons.add_box_outlined),
                          label: const Text('插入提示'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const ValueKey('treatment-priority'),
                        controller: _priorityController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(labelText: '紀錄的優先順序'),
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
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    key: const ValueKey('treatment-cancel'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    key: const ValueKey('treatment-save'),
                    onPressed: _isValid ? _save : null,
                    child: const Text('儲存並關閉'),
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
          key: ValueKey('treatment-selected-color-$label'),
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
