import 'package:flutter/material.dart';

class EmergencyHistoryPanel extends StatelessWidget {
  const EmergencyHistoryPanel({super.key, this.compact = false});

  final bool compact;

  static const _events = [
    ('12:53:28', '急救開始', '系統紀錄'),
    ('12:53:12', 'Epinephrine', '藥物'),
    ('12:52:46', '心外按壓', '急救措施'),
    ('12:52:20', '同步電擊', '急救措施'),
    ('12:51:55', '新增血壓 / 心跳', '生命徵象'),
  ];

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            const Icon(Icons.history, color: Color(0xFF176B72)),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                '急救紀錄 · 5 筆',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            _ExportBadge(icon: Icons.table_view, label: 'Excel'),
            const SizedBox(width: 8),
            _ExportBadge(icon: Icons.description_outlined, label: 'IOE 文本'),
          ],
        ),
      );
    }

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.history, color: Color(0xFF176B72), size: 21),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  '急救紀錄',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE7F2F1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  '5 筆',
                  style: TextStyle(
                    color: Color(0xFF176B72),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            '處置項目與發生時間',
            style: TextStyle(color: Color(0xFF85939A), fontSize: 12),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: ListView.separated(
              itemCount: _events.length,
              separatorBuilder: (context, index) => const SizedBox(height: 14),
              itemBuilder: (context, index) {
                final event = _events[index];
                return _HistoryEvent(
                  time: event.$1,
                  title: event.$2,
                  category: event.$3,
                  isLatest: index == 0,
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          const Text(
            '匯出紀錄',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          const _ExportButton(
            icon: Icons.table_view,
            label: '匯出 Excel',
            color: Color(0xFF287B57),
          ),
          const SizedBox(height: 8),
          const _ExportButton(
            icon: Icons.description_outlined,
            label: '匯出 IOE 文本',
            color: Color(0xFF176B72),
          ),
        ],
      ),
    );
  }
}

class _HistoryEvent extends StatelessWidget {
  const _HistoryEvent({
    required this.time,
    required this.title,
    required this.category,
    required this.isLatest,
  });

  final String time;
  final String title;
  final String category;
  final bool isLatest;

  @override
  Widget build(BuildContext context) {
    final color = isLatest ? const Color(0xFFD64B45) : const Color(0xFF176B72);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Icon(Icons.circle, size: 11, color: color),
            Container(width: 1, height: 38, color: const Color(0xFFE2E7E9)),
          ],
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                time,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(
                category,
                style: const TextStyle(color: Color(0xFF85939A), fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ExportButton extends StatelessWidget {
  const _ExportButton({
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
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 9),
          Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
          const Spacer(),
          Icon(Icons.arrow_forward, size: 16, color: color),
        ],
      ),
    );
  }
}

class _ExportBadge extends StatelessWidget {
  const _ExportBadge({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F5),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: const Color(0xFF176B72)),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }
}
