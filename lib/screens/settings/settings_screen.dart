import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/emergency_action_config.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    this.initialConfig = const EmergencyActionConfig(),
  });

  final EmergencyActionConfig initialConfig;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late EmergencyActionConfig _config;

  @override
  void initState() {
    super.initState();
    _config = widget.initialConfig.copyWith();
  }

  Future<void> _addAction(_ActionGroup group) async {
    var enteredName = '';
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('新增${group.label}'),
        content: TextField(
          autofocus: true,
          decoration: InputDecoration(
            labelText: '${group.label}名稱',
            hintText: group.hint,
            border: const OutlineInputBorder(),
          ),
          onChanged: (value) => enteredName = value,
          onSubmitted: (value) => Navigator.of(context).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(enteredName),
            child: const Text('新增'),
          ),
        ],
      ),
    );

    final normalizedName = name?.trim();
    if (normalizedName == null || normalizedName.isEmpty || !mounted) {
      return;
    }

    final items = _itemsFor(group);
    if (items.any(
      (item) => item.toLowerCase() == normalizedName.toLowerCase(),
    )) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('「$normalizedName」已存在')));
      return;
    }

    setState(() {
      _setItems(group, [...items, normalizedName]);
    });
  }

  List<String> _itemsFor(_ActionGroup group) {
    return switch (group) {
      _ActionGroup.treatment => _config.treatments,
      _ActionGroup.medication => _config.medications,
      _ActionGroup.outcome => _config.outcomes,
    };
  }

  void _setItems(_ActionGroup group, List<String> items) {
    _config = switch (group) {
      _ActionGroup.treatment => _config.copyWith(treatments: items),
      _ActionGroup.medication => _config.copyWith(medications: items),
      _ActionGroup.outcome => _config.copyWith(outcomes: items),
    };
  }

  void _reorder(_ActionGroup group, int oldIndex, int newIndex) {
    final items = [..._itemsFor(group)];
    if (oldIndex == newIndex ||
        oldIndex < 0 ||
        oldIndex >= items.length ||
        newIndex < 0 ||
        newIndex >= items.length) {
      return;
    }

    final item = items.removeAt(oldIndex);
    items.insert(math.min(newIndex, items.length), item);
    setState(() => _setItems(group, items));
  }

  void _saveAndReturn() {
    Navigator.of(context).pop(_config);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('設定處置與藥物'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        actions: [
          TextButton.icon(
            onPressed: _saveAndReturn,
            icon: const Icon(Icons.check),
            label: const Text('完成'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 900) {
              return Row(
                children: [
                  SizedBox(
                    width: 260,
                    child: _SettingsSidebar(
                      onAdd: _addAction,
                      onSave: _saveAndReturn,
                    ),
                  ),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: Color(0xFFE2E7E9),
                  ),
                  Expanded(child: _buildPreview()),
                ],
              );
            }

            return Column(
              children: [
                SizedBox(
                  height: 116,
                  child: _SettingsSidebar(
                    compact: true,
                    onAdd: _addAction,
                    onSave: _saveAndReturn,
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFE2E7E9)),
                Expanded(child: _buildPreview()),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildPreview() {
    return Container(
      color: const Color(0xFFF9FAFA),
      child: Column(
        children: [
          Expanded(
            flex: 2,
            child: _PreviewGroup(
              group: _ActionGroup.treatment,
              title: '處置',
              items: _config.treatments,
              onReorder: (oldIndex, newIndex) =>
                  _reorder(_ActionGroup.treatment, oldIndex, newIndex),
            ),
          ),
          Expanded(
            flex: 5,
            child: _PreviewGroup(
              group: _ActionGroup.medication,
              title: '藥物',
              items: _config.medications,
              onReorder: (oldIndex, newIndex) =>
                  _reorder(_ActionGroup.medication, oldIndex, newIndex),
            ),
          ),
          Expanded(
            flex: 2,
            child: _PreviewGroup(
              group: _ActionGroup.outcome,
              title: '急救結果',
              items: _config.outcomes,
              onReorder: (oldIndex, newIndex) =>
                  _reorder(_ActionGroup.outcome, oldIndex, newIndex),
            ),
          ),
        ],
      ),
    );
  }
}

enum _ActionGroup {
  treatment('處置', '例如：抽痰、氣管插管'),
  medication('藥物', '例如：藥物名稱或劑量'),
  outcome('急救結果', '例如：恢復循環');

  const _ActionGroup(this.label, this.hint);

  final String label;
  final String hint;
}

class _SettingsSidebar extends StatelessWidget {
  const _SettingsSidebar({
    required this.onAdd,
    required this.onSave,
    this.compact = false,
  });

  final ValueChanged<_ActionGroup> onAdd;
  final VoidCallback onSave;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Container(
        color: const Color(0xFFF0F1F2),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final group in _ActionGroup.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _AddActionButton(
                    group: group,
                    onPressed: () => onAdd(group),
                    compact: true,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return Container(
      color: const Color(0xFFF0F1F2),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '自訂急救項目',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 5),
          const Text(
            '在右側預覽拖曳按鈕可調整順序',
            style: TextStyle(color: Color(0xFF687A83), fontSize: 12),
          ),
          const SizedBox(height: 20),
          for (final group in _ActionGroup.values) ...[
            _AddActionButton(group: group, onPressed: () => onAdd(group)),
            const SizedBox(height: 10),
          ],
          const Spacer(),
          FilledButton.icon(
            onPressed: onSave,
            icon: const Icon(Icons.arrow_back),
            label: const Text('返回首頁'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF83C996),
              foregroundColor: const Color(0xFF173B22),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddActionButton extends StatelessWidget {
  const _AddActionButton({
    required this.group,
    required this.onPressed,
    this.compact = false,
  });

  final _ActionGroup group;
  final VoidCallback onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final icon = switch (group) {
      _ActionGroup.treatment => Icons.add,
      _ActionGroup.medication => Icons.medication_outlined,
      _ActionGroup.outcome => Icons.flag_outlined,
    };

    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: compact ? 17 : 20),
      label: Text(compact ? '新增${group.label}' : '新增${group.label}項目'),
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFFD1D1D4),
        foregroundColor: const Color(0xFF202426),
        alignment: Alignment.centerLeft,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 16,
          vertical: compact ? 12 : 15,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

class _PreviewGroup extends StatelessWidget {
  const _PreviewGroup({
    required this.group,
    required this.title,
    required this.items,
    required this.onReorder,
  });

  final _ActionGroup group;
  final String title;
  final List<String> items;
  final void Function(int oldIndex, int newIndex) onReorder;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFF444444))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 5),
            child: Text(
              '$title：',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (items.isEmpty) {
                  return Center(
                    child: Text(
                      '新增${group.label}後會顯示在這裡',
                      style: const TextStyle(color: Color(0xFF85939A)),
                    ),
                  );
                }

                const spacing = 10.0;
                final columns = math.max(
                  1,
                  math.min(5, (constraints.maxWidth / 155).floor()),
                );
                final itemWidth =
                    (constraints.maxWidth - spacing * (columns - 1)) / columns;

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
                  child: Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: [
                      for (var index = 0; index < items.length; index++)
                        SizedBox(
                          width: itemWidth,
                          height: 60,
                          child: _DraggablePreviewItem(
                            group: group,
                            index: index,
                            label: items[index],
                            onReorder: onReorder,
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DraggedAction {
  const _DraggedAction({required this.group, required this.index});

  final _ActionGroup group;
  final int index;
}

class _DraggablePreviewItem extends StatelessWidget {
  const _DraggablePreviewItem({
    required this.group,
    required this.index,
    required this.label,
    required this.onReorder,
  });

  final _ActionGroup group;
  final int index;
  final String label;
  final void Function(int oldIndex, int newIndex) onReorder;

  @override
  Widget build(BuildContext context) {
    return DragTarget<_DraggedAction>(
      onWillAcceptWithDetails: (details) => details.data.group == group,
      onAcceptWithDetails: (details) => onReorder(details.data.index, index),
      builder: (context, candidates, rejected) {
        return LongPressDraggable<_DraggedAction>(
          data: _DraggedAction(group: group, index: index),
          feedback: Material(
            color: Colors.transparent,
            child: SizedBox(
              width: 150,
              height: 60,
              child: _PreviewButton(label: label, highlighted: true),
            ),
          ),
          childWhenDragging: Opacity(
            opacity: 0.3,
            child: _PreviewButton(label: label),
          ),
          child: _PreviewButton(
            label: label,
            highlighted: candidates.isNotEmpty,
          ),
        );
      },
    );
  }
}

class _PreviewButton extends StatelessWidget {
  const _PreviewButton({required this.label, this.highlighted = false});

  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: highlighted ? const Color(0xFFE1F0EF) : const Color(0xFFDADADA),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: highlighted
              ? const Color(0xFF176B72)
              : const Color(0xFFDADADA),
        ),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      ),
    );
  }
}
