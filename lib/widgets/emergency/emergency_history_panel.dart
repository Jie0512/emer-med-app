import 'package:flutter/material.dart';

import '../../models/emergency_patient.dart';

class EmergencyHistoryPanel extends StatelessWidget {
  const EmergencyHistoryPanel({
    super.key,
    required this.patientName,
    required this.records,
    this.compact = false,
  });

  final String patientName;
  final List<EmergencyRecord> records;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final count = records.length;
    if (compact) {
      return Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.history, color: Color(0xFF176B72)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$patientName 急救紀錄 · $count 筆',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                _ExportBadge(icon: Icons.table_view, label: 'Excel'),
                const SizedBox(width: 8),
                _ExportBadge(icon: Icons.description_outlined, label: 'IOE 文本'),
              ],
            ),
            const SizedBox(height: 6),
            Expanded(
              child: records.isEmpty
                  ? const Center(
                      child: Text(
                        '尚無急救紀錄',
                        style: TextStyle(color: Color(0xFF85939A)),
                      ),
                    )
                  : ListView.separated(
                      itemCount: count,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final record = records[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 58,
                                child: Text(
                                  _formatTime(record.timestamp),
                                  style: const TextStyle(
                                    color: Color(0xFF176B72),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      record.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (record.dosage != null)
                                      Text(
                                        '劑量：${_formatDosage(record.dosage!)} ${record.dosageUnit}',
                                        style: const TextStyle(
                                          color: Color(0xFF85939A),
                                          fontSize: 10,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                record.category,
                                style: const TextStyle(
                                  color: Color(0xFF85939A),
                                  fontSize: 11,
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
              Expanded(
                child: Text(
                  '$patientName 急救紀錄',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE7F2F1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$count 筆',
                  style: const TextStyle(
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
            child: records.isEmpty
                ? const Center(
                    child: Text(
                      '尚無急救紀錄',
                      style: TextStyle(color: Color(0xFF85939A)),
                    ),
                  )
                : ListView.separated(
                    itemCount: count,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final record = records[index];
                      return _HistoryEvent(
                        time: _formatTime(record.timestamp),
                        title: record.title,
                        category: record.category,
                        dosage: record.dosage,
                        dosageUnit: record.dosageUnit,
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

  static String _formatTime(DateTime time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}:'
      '${time.second.toString().padLeft(2, '0')}';

  static String _formatDosage(double dosage) =>
      dosage == dosage.truncateToDouble()
      ? dosage.toStringAsFixed(0)
      : dosage.toString();
}

class _HistoryEvent extends StatelessWidget {
  const _HistoryEvent({
    required this.time,
    required this.title,
    required this.category,
    required this.dosage,
    required this.dosageUnit,
    required this.isLatest,
  });

  final String time;
  final String title;
  final String category;
  final double? dosage;
  final String dosageUnit;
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
              if (dosage != null) ...[
                const SizedBox(height: 2),
                Text(
                  '劑量：${EmergencyHistoryPanel._formatDosage(dosage!)} $dosageUnit',
                  style: const TextStyle(
                    color: Color(0xFF85939A),
                    fontSize: 11,
                  ),
                ),
              ],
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
