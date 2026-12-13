import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../../models/emergency_action_config.dart';
import '../../widgets/emergency/custom_medication_action_dialog.dart';
import '../../widgets/emergency/custom_treatment_dialog.dart';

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
    if (group == _ActionGroup.treatment) {
      await _addTreatmentAction();
      return;
    }
    if (group == _ActionGroup.medication) {
      await _addMedicationAction();
      return;
    }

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

  Future<void> _addTreatmentAction() async {
    final action = await showDialog<TreatmentAction>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const CustomTreatmentDialog(),
    );
    if (action == null || !mounted) return;
    if (_config.treatmentActions.any(
      (existing) => existing.name.toLowerCase() == action.name.toLowerCase(),
    )) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('「${action.name}」已存在')));
      return;
    }
    setState(() {
      _config = _config.copyWith(
        treatmentActions: [..._config.treatmentActions, action],
      );
    });
  }

  Future<void> _addMedicationAction() async {
    final action = await showDialog<MedicationAction>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const CustomMedicationActionDialog(),
    );
    if (action == null || !mounted) return;
    if (_config.medicationActions.any(
      (existing) => existing.name.toLowerCase() == action.name.toLowerCase(),
    )) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('「${action.name}」已存在')));
      return;
    }
    setState(() {
      _config = _config.copyWith(
        medicationActions: [..._config.medicationActions, action],
      );
    });
  }

  Future<void> _deleteTreatmentAction(String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('刪除自訂處置'),
        content: Text('確定刪除「$name」嗎？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('確定刪除'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _config = _config.copyWith(
        treatmentActions: _config.treatmentActions
            .where((action) => action.name != name)
            .toList(),
      );
    });
  }

  Future<void> _deleteMedicationAction(String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('刪除自訂藥物'),
        content: Text('確定刪除「$name」嗎？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('確定刪除'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _config = _config.copyWith(
        medicationActions: _config.medicationActions
            .where((action) => action.name != name)
            .toList(),
      );
    });
  }

  List<String> _itemsFor(_ActionGroup group) {
    return switch (group) {
      _ActionGroup.treatment =>
        _config.sortedTreatmentActions.map((action) => action.name).toList(),
      _ActionGroup.medication =>
        _config.sortedMedicationActions.map((action) => action.name).toList(),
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
    setState(() {
      if (group == _ActionGroup.treatment) {
        final actionsByName = {
          for (final action in _config.treatmentActions) action.name: action,
        };
        _config = _config.copyWith(
          treatmentActions: [
            for (final entry in items.indexed)
              actionsByName[entry.$2]!.copyWith(priority: entry.$1),
          ],
        );
      } else if (group == _ActionGroup.medication) {
        final actionsByName = {
          for (final action in _config.medicationActions) action.name: action,
        };
        _config = _config.copyWith(
          medicationActions: [
            for (final entry in items.indexed)
              actionsByName[entry.$2]!.copyWith(priority: entry.$1),
          ],
        );
      } else {
        _setItems(group, items);
      }
    });
  }

  void _saveAndReturn() {
    Navigator.of(context).pop(_config);
  }

  bool get _hasUnsavedChanges =>
      !listEquals(
        _config.treatmentActions,
        widget.initialConfig.treatmentActions,
      ) ||
      !listEquals(
        _config.medicationActions,
        widget.initialConfig.medicationActions,
      ) ||
      !listEquals(_config.outcomes, widget.initialConfig.outcomes);

  Future<void> _returnHome() async {
    if (!_hasUnsavedChanges) {
      Navigator.of(context).pop();
      return;
    }

    final discardChanges = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('變更項目未更新'),
        content: const Text('是否放棄？選「否」返回設定頁後，請按「確定更新」套用變更。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('否'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('是'),
          ),
        ],
      ),
    );

    if (discardChanges == true && mounted) {
      Navigator.of(context).pop();
    }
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
            label: const Text('確定更新'),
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
                      onReturnHome: _returnHome,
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
                    onReturnHome: _returnHome,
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
            flex: 3,
            child: _PreviewGroup(
              key: const ValueKey('settings-preview-treatment'),
              group: _ActionGroup.treatment,
              title: '處置',
              items: _config.sortedTreatmentActions
                  .map((action) => action.name)
                  .toList(),
              textColors: {
                for (final action in _config.treatmentActions)
                  action.name: action.textColor,
              },
              backgroundColors: {
                for (final action in _config.treatmentActions)
                  action.name: action.backgroundColor,
              },
              deletableItems: _config.treatmentActions
                  .where(
                    (action) => !EmergencyActionConfig.defaultTreatments
                        .contains(action.name),
                  )
                  .map((action) => action.name)
                  .toSet(),
              onDelete: _deleteTreatmentAction,
              onReorder: (oldIndex, newIndex) =>
                  _reorder(_ActionGroup.treatment, oldIndex, newIndex),
            ),
          ),
          Expanded(
            flex: 3,
            child: _PreviewGroup(
              key: const ValueKey('settings-preview-medication'),
              group: _ActionGroup.medication,
              title: '藥物',
              items: _config.sortedMedicationActions
                  .map((action) => action.name)
                  .toList(),
              textColors: {
                for (final action in _config.medicationActions)
                  action.name: action.textColor,
              },
              backgroundColors: {
                for (final action in _config.medicationActions)
                  action.name: action.backgroundColor,
              },
              onReorder: (oldIndex, newIndex) =>
                  _reorder(_ActionGroup.medication, oldIndex, newIndex),
              deletableItems: _config.medicationActions
                  .where(
                    (action) => !EmergencyActionConfig.defaultMedications
                        .contains(action.name),
                  )
                  .map((action) => action.name)
                  .toSet(),
              onDelete: _deleteMedicationAction,
            ),
          ),
          Expanded(
            flex: 2,
            child: _PreviewGroup(
              key: const ValueKey('settings-preview-outcome'),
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
    required this.onReturnHome,
    this.compact = false,
  });

  final ValueChanged<_ActionGroup> onAdd;
  final VoidCallback onReturnHome;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Container(
        color: const Color(0xFFF0F3F4),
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
      color: const Color(0xFFF0F3F4),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '自訂急救項目',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 5),
          const Text(
            '在右側預覽拖曳按鈕可調整順序',
            style: TextStyle(color: Color(0xFF85939A), fontSize: 12),
          ),
          const SizedBox(height: 20),
          for (final group in _ActionGroup.values) ...[
            _AddActionButton(group: group, onPressed: () => onAdd(group)),
            const SizedBox(height: 10),
          ],
          const Spacer(),
          OutlinedButton.icon(
            key: const ValueKey('settings-return-home'),
            onPressed: onReturnHome,
            icon: const Icon(Icons.arrow_back),
            label: const Text('返回首頁'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF176B72),
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: const BorderSide(color: Color(0xFFE2E7E9)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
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
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF176B72),
        alignment: Alignment.centerLeft,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 16,
          vertical: compact ? 12 : 15,
        ),
        side: const BorderSide(color: Color(0xFFE2E7E9)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      ),
    );
  }
}

class _PreviewGroup extends StatelessWidget {
  const _PreviewGroup({
    super.key,
    required this.group,
    required this.title,
    required this.items,
    required this.onReorder,
    this.textColors = const {},
    this.backgroundColors = const {},
    this.deletableItems = const {},
    this.onDelete,
  });

  final _ActionGroup group;
  final String title;
  final List<String> items;
  final void Function(int oldIndex, int newIndex) onReorder;
  final Map<String, int> textColors;
  final Map<String, int> backgroundColors;
  final Set<String> deletableItems;
  final ValueChanged<String>? onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E7E9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 17,
                  decoration: BoxDecoration(
                    color: const Color(0xFF176B72),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    '拖曳調整順序',
                    style: TextStyle(color: Color(0xFF85939A), fontSize: 11),
                  ),
                ),
              ],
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
                  padding: const EdgeInsets.fromLTRB(14, 2, 14, 12),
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
                            textColor:
                                textColors[items[index]] ??
                                emergencyActionDefaultTextColor,
                            backgroundColor:
                                backgroundColors[items[index]] ??
                                emergencyActionDefaultBackgroundColor,
                            canDelete: deletableItems.contains(items[index]),
                            onDelete: onDelete == null
                                ? null
                                : () => onDelete!(items[index]),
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
    required this.textColor,
    required this.backgroundColor,
    required this.canDelete,
    this.onDelete,
  });

  final _ActionGroup group;
  final int index;
  final String label;
  final void Function(int oldIndex, int newIndex) onReorder;
  final int textColor;
  final int backgroundColor;
  final bool canDelete;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return DragTarget<_DraggedAction>(
      onWillAcceptWithDetails: (details) => details.data.group == group,
      onAcceptWithDetails: (details) => onReorder(details.data.index, index),
      builder: (context, candidates, rejected) {
        return Draggable<_DraggedAction>(
          data: _DraggedAction(group: group, index: index),
          feedback: Material(
            color: Colors.transparent,
            child: SizedBox(
              width: 150,
              height: 60,
              child: _PreviewButton(
                label: label,
                highlighted: true,
                textColor: textColor,
                backgroundColor: backgroundColor,
              ),
            ),
          ),
          childWhenDragging: Opacity(
            opacity: 0.3,
            child: _PreviewButton(
              label: label,
              textColor: textColor,
              backgroundColor: backgroundColor,
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: _PreviewButton(
                  label: label,
                  highlighted: candidates.isNotEmpty,
                  textColor: textColor,
                  backgroundColor: backgroundColor,
                ),
              ),
              if (canDelete)
                Positioned(
                  top: 0,
                  right: 0,
                  child: IconButton(
                    key: ValueKey('delete-${group.name}-$label'),
                    tooltip: '刪除$label',
                    onPressed: onDelete,
                    icon: const Icon(Icons.close, size: 16),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 28,
                      height: 28,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _PreviewButton extends StatelessWidget {
  const _PreviewButton({
    required this.label,
    this.highlighted = false,
    this.textColor = 0xFF000000,
    this.backgroundColor = 0xFFFFFFFF,
  });

  final String label;
  final bool highlighted;
  final int textColor;
  final int backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: highlighted ? const Color(0xFFE7F2F1) : Color(backgroundColor),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: highlighted
              ? const Color(0xFF176B72)
              : const Color(0xFFE2E7E9),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080D262B),
            blurRadius: 7,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: Color(textColor),
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
