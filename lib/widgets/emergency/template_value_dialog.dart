import 'package:flutter/material.dart';

class TemplateValueDialog extends StatefulWidget {
  const TemplateValueDialog({super.key, required this.template});

  final String template;

  @override
  State<TemplateValueDialog> createState() => _TemplateValueDialogState();
}

class _TemplateValueDialogState extends State<TemplateValueDialog> {
  late final List<RegExpMatch> _placeholders;
  late final List<TextEditingController> _controllers;
  String? _error;

  @override
  void initState() {
    super.initState();
    _placeholders = RegExp(r'\{([^{}]+)\}')
        .allMatches(widget.template)
        .toList();
    _controllers = List.generate(
      _placeholders.length,
      (_) => TextEditingController(),
    );
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _confirm() {
    if (_controllers.any((controller) => controller.text.trim().isEmpty)) {
      setState(() => _error = '請填寫所有數值');
      return;
    }
    var placeholderIndex = 0;
    final result = widget.template.replaceAllMapped(
      RegExp(r'\{([^{}]+)\}'),
      (_) => _controllers[placeholderIndex++].text.trim(),
    );
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final parts = RegExp(r'\{([^{}]+)\}').allMatches(widget.template).toList();
    final children = <Widget>[];
    var offset = 0;
    for (var index = 0; index < parts.length; index++) {
      final match = parts[index];
      if (match.start > offset) {
        children.add(Text(widget.template.substring(offset, match.start)));
      }
      children.add(
        SizedBox(
          width: 92,
          child: TextField(
            key: ValueKey('template-value-$index'),
            controller: _controllers[index],
            textAlign: TextAlign.center,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 6),
            ),
          ),
        ),
      );
      offset = match.end;
    }
    if (offset < widget.template.length) {
      children.add(Text(widget.template.substring(offset)));
    }

    return AlertDialog(
      key: const ValueKey('template-value-dialog'),
      title: const Text('請輸入數值'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Wrap(
          key: const ValueKey('template-value-fields'),
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          runSpacing: 8,
          children: children,
        ),
      ),
      actions: [
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        TextButton(
          key: const ValueKey('template-value-cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        TextButton(
          key: const ValueKey('template-value-confirm'),
          onPressed: _confirm,
          child: const Text('確認'),
        ),
      ],
    );
  }
}
