import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/emergency_action_config.dart';

class EmergencyActionPanel extends StatefulWidget {
  const EmergencyActionPanel({
    super.key,
    this.config = const EmergencyActionConfig(),
    required this.patientId,
    required this.patientName,
    required this.recordCount,
    required this.latestRecordTitle,
    this.epinephrineCountdown,
    this.medicationCountdowns = const [],
    required this.onRecordAction,
    required this.onStartEmergency,
  });

  final EmergencyActionConfig config;
  final String patientId;
  final String patientName;
  final int recordCount;
  final String latestRecordTitle;
  final String? epinephrineCountdown;
  final List<String> medicationCountdowns;
  final void Function(String title, String category) onRecordAction;
  final Future<bool> Function() onStartEmergency;
  static const _teal = Color(0xFF176B72);
  static const _emergencyRed = Color(0xFFD64B45);

  @override
  State<EmergencyActionPanel> createState() => _EmergencyActionPanelState();
}

class _EmergencyActionPanelState extends State<EmergencyActionPanel> {
  final Map<String, Stopwatch> _patientStopwatches = {};
  final Set<String> _completedPatients = {};
  Timer? _timer;

  Stopwatch get _currentStopwatch =>
      _patientStopwatches.putIfAbsent(widget.patientId, Stopwatch.new);

  Future<void> _startEmergency() async {
    final patientId = widget.patientId;
    final shouldStart = await widget.onStartEmergency();
    if (!shouldStart || !mounted) return;

    final stopwatch = _patientStopwatches.putIfAbsent(patientId, Stopwatch.new);
    _completedPatients.remove(patientId);
    stopwatch
      ..stop()
      ..reset()
      ..start();
    _timer ??= Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() {}),
    );

    setState(() {});
  }

  void _completeEmergency(String outcome) {
    if (!_completedPatients.add(widget.patientId)) return;

    _currentStopwatch.stop();
    if (!_patientStopwatches.values.any((stopwatch) => stopwatch.isRunning)) {
      _timer?.cancel();
      _timer = null;
    }
    setState(() {});
    widget.onRecordAction(outcome, '急救結果');
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.config;
    return Container(
      color: const Color(0xFFF9FAFA),
      child: Column(
        children: [
          Expanded(
            flex: 15,
            child: _FixedBand(
              key: ValueKey('fixed-resuscitation-controls'),
              child: _TimerAndEvents(
                patientName: widget.patientName,
                recordCount: widget.recordCount,
                latestRecordTitle: widget.latestRecordTitle,
                elapsedTime: _formatElapsedTime(_currentStopwatch.elapsed),
                onStartEmergency: () => _startEmergency(),
                onRecordAction: widget.onRecordAction,
              ),
            ),
          ),
          Expanded(
            flex: 35,
            child: _ScrollableBand(
              scrollId: 'treatment-actions',
              title: '處置',
              subtitle: '常用急救措施',
              child: _ActionGrid(
                actions: config.sortedTreatmentActions
                    .map((action) => action.name)
                    .toList(),
                columns: 4,
                category: '急救措施',
                onAction: widget.onRecordAction,
                textColors: {
                  for (final action in config.treatmentActions)
                    action.name: action.textColor,
                },
                backgroundColors: {
                  for (final action in config.treatmentActions)
                    action.name: action.backgroundColor,
                },
              ),
            ),
          ),
          Expanded(
            flex: 35,
            child: _ScrollableBand(
              scrollId: 'medication-actions',
              title: '藥物',
              subtitle: '常用急救藥物',
              child: _ActionGrid(
                actions: [
                  ...config.sortedMedicationActions
                      .map((action) => action.name)
                      .where((action) => action != '其他'),
                  '其他',
                ],
                columns: 4,
                category: '藥物',
                onAction: widget.onRecordAction,
                textColors: {
                  for (final action in config.medicationActions)
                    action.name: action.textColor,
                },
                backgroundColors: {
                  for (final action in config.medicationActions)
                    action.name: action.backgroundColor,
                },
                header:
                    widget.epinephrineCountdown == null &&
                        widget.medicationCountdowns.isEmpty
                    ? null
                    : Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (widget.epinephrineCountdown != null)
                              Text(
                                'Epinephrine 倒數 ${widget.epinephrineCountdown}',
                                key: const ValueKey('epinephrine-countdown'),
                                style: const TextStyle(
                                  color: Color(0xFF176B72),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            for (final countdown in widget.medicationCountdowns)
                              Text(
                                countdown,
                                style: const TextStyle(
                                  color: Color(0xFF176B72),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
          Expanded(
            flex: 15,
            child: _FixedBand(
              key: const ValueKey('fixed-resuscitation-outcome'),
              title: '急救結果',
              child: Row(
                children: [
                  for (var index = 0; index < config.outcomes.length; index++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: index == config.outcomes.length - 1 ? 0 : 12,
                        ),
                        child: _ResultCard(
                          icon: index == 0
                              ? Icons.favorite_border
                              : Icons.close,
                          label: config.outcomes[index],
                          color: index == 0
                              ? EmergencyActionPanel._teal
                              : EmergencyActionPanel._emergencyRed,
                          onTap: () =>
                              _completeEmergency(config.outcomes[index]),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _formatElapsedTime(Duration elapsed) {
    final hours = elapsed.inHours.toString().padLeft(2, '0');
    final minutes = (elapsed.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (elapsed.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }
}

class _FixedBand extends StatelessWidget {
  const _FixedBand({super.key, required this.child, this.title});

  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE2E7E9))),
      ),
      padding: EdgeInsets.fromLTRB(
        18,
        title == null ? 2 : 0,
        18,
        title == null ? 2 : 4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                title!,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _ScrollableBand extends StatelessWidget {
  const _ScrollableBand({
    required this.scrollId,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String scrollId;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE2E7E9))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 7),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 17,
                  decoration: BoxDecoration(
                    color: EmergencyActionPanel._teal,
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
                Expanded(
                  child: Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF85939A),
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              key: PageStorageKey<String>(scrollId),
              primary: false,
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 2, 18, 12),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimerAndEvents extends StatelessWidget {
  const _TimerAndEvents({
    required this.patientName,
    required this.recordCount,
    required this.latestRecordTitle,
    required this.elapsedTime,
    required this.onStartEmergency,
    required this.onRecordAction,
  });

  final String patientName;
  final int recordCount;
  final String latestRecordTitle;
  final String elapsedTime;
  final VoidCallback onStartEmergency;
  final void Function(String title, String category) onRecordAction;
  static const _emergencyRed = Color(0xFFD64B45);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: constraints.maxWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.timer_outlined,
                      color: _emergencyRed,
                      size: 19,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      elapsedTime,
                      key: const ValueKey('emergency-elapsed-time'),
                      style: const TextStyle(
                        color: _emergencyRed,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Icon(
                      Icons.person_outline,
                      color: EmergencyActionPanel._teal,
                      size: 17,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '$patientName · $recordCount 筆紀錄 · 最近：$latestRecordTitle',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: EmergencyActionPanel._teal,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 7,
                  runSpacing: 4,
                  children: [
                    _HeaderChip(
                      label: '急救開始情形',
                      icon: Icons.play_circle_outline,
                      onTap: onStartEmergency,
                    ),
                    _HeaderChip(
                      label: '新增血壓 / 心跳',
                      icon: Icons.favorite_border,
                      onTap: () => onRecordAction('新增血壓 / 心跳', '生命徵象'),
                    ),
                    _HeaderChip(
                      label: '急救結束情形',
                      icon: Icons.flag_outlined,
                      onTap: () => onRecordAction('急救結束情形', '系統紀錄'),
                    ),
                    _HeaderChip(
                      label: '呼叫醫師',
                      icon: Icons.campaign_outlined,
                      onTap: () => onRecordAction('呼叫醫師', '通報'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HeaderChip extends StatelessWidget {
  const _HeaderChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE2E7E9)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: EmergencyActionPanel._teal),
              const SizedBox(width: 5),
              Text(label, style: const TextStyle(fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionGrid extends StatelessWidget {
  const _ActionGrid({
    required this.actions,
    required this.columns,
    required this.category,
    required this.onAction,
    this.header,
    this.textColors = const {},
    this.backgroundColors = const {},
  });

  final List<String> actions;
  final int columns;
  final String category;
  final void Function(String title, String category) onAction;
  final Widget? header;
  final Map<String, int> textColors;
  final Map<String, int> backgroundColors;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?header,
        LayoutBuilder(
          builder: (context, constraints) {
            final actualColumns = constraints.maxWidth < 390 ? 2 : columns;
            const spacing = 9.0;
            final tileWidth =
                (constraints.maxWidth - spacing * (actualColumns - 1)) /
                actualColumns;

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final action in actions)
                  Builder(
                    builder: (context) {
                      final background = Color(
                        backgroundColors[action] ?? 0xFFFFFFFF,
                      );
                      final foreground = Color(
                        textColors[action] ?? 0xFF263238,
                      );
                      return SizedBox(
                        key: ValueKey<String>('action-$category-$action'),
                        width: tileWidth,
                        height: 58,
                        child: Material(
                          color: background,
                          borderRadius: BorderRadius.circular(11),
                          child: InkWell(
                            onTap: () => onAction(action, category),
                            borderRadius: BorderRadius.circular(11),
                            child: Container(
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(
                                  color: const Color(0xFFE2E7E9),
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
                                action,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: foreground,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: const Color(0xFFE2E7E9)),
          ),
          alignment: Alignment.center,
          constraints: const BoxConstraints(minHeight: 54),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 24, color: color),
              const SizedBox(width: 9),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
