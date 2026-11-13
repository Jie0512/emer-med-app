import 'package:flutter/material.dart';

import '../../models/emergency_action_config.dart';

class EmergencyActionPanel extends StatelessWidget {
  const EmergencyActionPanel({
    super.key,
    this.config = const EmergencyActionConfig(),
  });

  final EmergencyActionConfig config;
  static const _teal = Color(0xFF176B72);
  static const _emergencyRed = Color(0xFFD64B45);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF9FAFA),
      child: Column(
        children: [
          const Expanded(
            flex: 15,
            child: _FixedBand(
              key: ValueKey('fixed-resuscitation-controls'),
              child: _TimerAndEvents(),
            ),
          ),
          Expanded(
            flex: 35,
            child: _ScrollableBand(
              scrollId: 'treatment-actions',
              title: '處置',
              subtitle: '常用急救措施',
              child: _ActionGrid(actions: config.treatments, columns: 3),
            ),
          ),
          Expanded(
            flex: 35,
            child: _ScrollableBand(
              scrollId: 'medication-actions',
              title: '藥物',
              subtitle: '常用急救藥物',
              child: _ActionGrid(actions: config.medications, columns: 3),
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
                          color: index == 0 ? _teal : _emergencyRed,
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
  const _TimerAndEvents();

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
                const Row(
                  children: [
                    Icon(Icons.timer_outlined, color: _emergencyRed, size: 19),
                    SizedBox(width: 6),
                    Text(
                      '00:00:40',
                      style: TextStyle(
                        color: _emergencyRed,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Wrap(
                  spacing: 7,
                  runSpacing: 4,
                  children: [
                    _HeaderChip(
                      label: '急救開始情形',
                      icon: Icons.play_circle_outline,
                    ),
                    _HeaderChip(
                      label: '新增血壓 / 心跳',
                      icon: Icons.favorite_border,
                    ),
                    _HeaderChip(label: '急救結束情形', icon: Icons.flag_outlined),
                    _HeaderChip(label: '呼叫醫師', icon: Icons.campaign_outlined),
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
  const _HeaderChip({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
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
    );
  }
}

class _ActionGrid extends StatelessWidget {
  const _ActionGrid({required this.actions, required this.columns});

  final List<String> actions;
  final int columns;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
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
              SizedBox(
                width: tileWidth,
                height: 58,
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: const Color(0xFFE2E7E9)),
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
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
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
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
