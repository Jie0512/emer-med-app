import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/emergency_patient.dart';
import '../../services/emergency_excel_export.dart';
import '../../services/emergency_oie_export.dart';

typedef ExcelSaveCallback = Future<String?> Function({
  required String name,
  required Uint8List bytes,
});

class EmergencyHistoryPanel extends StatelessWidget {
  const EmergencyHistoryPanel({
    super.key,
    required this.patientName,
    required this.records,
    this.selectedEpisode,
    this.initialAssessment,
    this.outcomeAssessment,
    this.emergencyLog,
    this.compact = false,
    this.episodes = const [],
    this.selectedEpisodeId,
    this.onEpisodeSelected,
    this.onDeleteRecord,
    this.onDeleteAll,
    this.saveExcelFile,
  });

  final String patientName;
  final List<EmergencyRecord> records;
  final EmergencyEpisode? selectedEpisode;
  final Map<String, dynamic>? initialAssessment;
  final Map<String, dynamic>? outcomeAssessment;
  final Map<String, dynamic>? emergencyLog;
  final bool compact;
  final List<EmergencyEpisode> episodes;
  final int? selectedEpisodeId;
  final ValueChanged<int>? onEpisodeSelected;
  final Future<bool> Function(EmergencyRecord record)? onDeleteRecord;
  final Future<bool> Function()? onDeleteAll;
  final ExcelSaveCallback? saveExcelFile;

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
                _ExportBadge(
                  key: const ValueKey('excel-export-button'),
                  icon: Icons.table_view,
                  label: 'Excel',
                  onPressed: () => _exportExcel(context),
                ),
                const SizedBox(width: 8),
                _ExportBadge(
                  key: const ValueKey('oie-export-button'),
                  icon: Icons.description_outlined,
                  label: '複製 OIE',
                  onPressed: () => _copyOie(context),
                ),
                if ((episodes.isNotEmpty || count > 0) && onDeleteAll != null)
                  IconButton(
                    key: const ValueKey('delete-all-emergency-records'),
                    tooltip: '刪除全部急救紀錄',
                    onPressed: () => _confirmDeleteAll(context),
                    color: const Color(0xFFD64B45),
                    icon: const Icon(Icons.delete_sweep_outlined),
                  ),
              ],
            ),
            if (episodes.isNotEmpty) ...[
              const SizedBox(height: 6),
              _buildEpisodeSelector(),
            ],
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
                        return _withDeleteSwipe(
                          context,
                          record,
                          Padding(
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
              if ((episodes.isNotEmpty || count > 0) && onDeleteAll != null)
                IconButton(
                  key: const ValueKey('delete-all-emergency-records'),
                  tooltip: '刪除全部急救紀錄',
                  onPressed: () => _confirmDeleteAll(context),
                  color: const Color(0xFFD64B45),
                  icon: const Icon(Icons.delete_sweep_outlined),
                ),
            ],
          ),
          if (episodes.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildEpisodeSelector(),
          ],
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
                      return _withDeleteSwipe(
                        context,
                        record,
                        _HistoryEvent(
                          time: _formatTime(record.timestamp),
                          title: record.title,
                          category: record.category,
                          dosage: record.dosage,
                          dosageUnit: record.dosageUnit,
                          isLatest: index == 0,
                        ),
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
          _ExportButton(
            key: const ValueKey('excel-export-button'),
            icon: Icons.table_view,
            label: '匯出 Excel',
            color: Color(0xFF287B57),
            onPressed: () => _exportExcel(context),
          ),
          const SizedBox(height: 8),
          _ExportButton(
            key: const ValueKey('oie-export-button'),
            icon: Icons.description_outlined,
            label: '複製 OIE',
            color: Color(0xFF176B72),
            onPressed: () => _copyOie(context),
          ),
        ],
      ),
    );
  }

  Widget _withDeleteSwipe(
    BuildContext context,
    EmergencyRecord record,
    Widget child,
  ) {
    if (record.serverId == null || onDeleteRecord == null) return child;
    return ClipRect(
      child: Dismissible(
        key: ValueKey('emergency-record-${record.serverId}'),
        direction: DismissDirection.endToStart,
        background: Align(
          alignment: Alignment.centerRight,
          child: SizedBox(
            width: 140,
            child: Container(
              alignment: Alignment.center,
              color: const Color(0xFFD64B45),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.delete_outline, color: Colors.white),
                  SizedBox(width: 6),
                  Text(
                    '刪除',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        confirmDismiss: (_) => _confirmDeleteRecord(context, record),
        child: child,
      ),
    );
  }

  Widget _buildEpisodeSelector() {
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: '急救次數',
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        border: OutlineInputBorder(),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          key: const ValueKey('emergency-episode-dropdown'),
          value: selectedEpisodeId,
          isExpanded: true,
          hint: const Text('選擇急救紀錄'),
          items: [
            for (var index = 0; index < episodes.length; index++)
              DropdownMenuItem(
                value: episodes[index].id,
                child: Text(
                  '第 ${index + 1} 次 · ${_formatEpisodeTime(episodes[index].startTime)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: onEpisodeSelected == null
              ? null
              : (episodeId) {
                  if (episodeId != null) onEpisodeSelected!(episodeId);
                },
        ),
      ),
    );
  }

  String _formatEpisodeTime(DateTime? time) {
    if (time == null) return '時間未記錄';
    final localTime = time.toLocal();
    return '${localTime.year}/${localTime.month.toString().padLeft(2, '0')}/'
        '${localTime.day.toString().padLeft(2, '0')} '
        '${localTime.hour.toString().padLeft(2, '0')}:'
        '${localTime.minute.toString().padLeft(2, '0')}';
  }

  Future<bool> _confirmDeleteRecord(
    BuildContext context,
    EmergencyRecord record,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('確定刪除紀錄？'),
        content: Text('確定要刪除「${record.title}」嗎？此操作無法復原。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFD64B45),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('確定刪除'),
          ),
        ],
      ),
    );
    if (confirmed != true || onDeleteRecord == null || !context.mounted) {
      return false;
    }
    return onDeleteRecord!(record);
  }

  Future<void> _confirmDeleteAll(BuildContext context) async {
    final selectedIndex = episodes.indexWhere(
      (episode) => episode.id == selectedEpisodeId,
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('確定刪除全部急救紀錄？'),
        content: Text(
          selectedIndex < 0
              ? '將刪除目前這次急救的所有紀錄及相關評估資料，此操作無法復原。'
              : '將刪除第 ${selectedIndex + 1} 次急救的所有紀錄及相關評估資料，此操作無法復原。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFD64B45),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('確定刪除'),
          ),
        ],
      ),
    );
    if (confirmed == true && onDeleteAll != null && context.mounted) {
      await onDeleteAll!();
    }
  }

  static String _formatTime(DateTime time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}:'
      '${time.second.toString().padLeft(2, '0')}';

  static String _formatDosage(double dosage) =>
      dosage == dosage.truncateToDouble()
      ? dosage.toStringAsFixed(0)
      : dosage.toString();

  Future<void> _copyOie(BuildContext context) async {
    final text = EmergencyOieExport.build(
      episode: selectedEpisode,
      records: records,
      initialAssessment: initialAssessment,
      outcomeAssessment: outcomeAssessment,
      emergencyLog: emergencyLog,
    );
    try {
      await Clipboard.setData(ClipboardData(text: text));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('複製 OIE 紀錄失敗：$error')));
      return;
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('已複製到剪貼簿')));
  }

  Future<void> _exportExcel(BuildContext context) async {
    try {
      final bytes = EmergencyExcelExport.build(
        patientName: patientName,
        episode: selectedEpisode,
        records: records,
        initialAssessment: initialAssessment,
        outcomeAssessment: outcomeAssessment,
        emergencyLog: emergencyLog,
      );
      final name = EmergencyExcelExport.fileName(
        patientName,
        selectedEpisode?.startTime,
      );
      final savedLocation = saveExcelFile == null
          ? await FileSaver.instance.saveAs(
              name: name,
              bytes: bytes,
              fileExtension: 'xlsx',
              mimeType: MimeType.microsoftExcel,
              dialogTitle: '匯出急救紀錄',
            )
          : await saveExcelFile!(name: name, bytes: bytes);
      if (savedLocation == null) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Excel 匯出已取消或未完成')));
        return;
      }
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('匯出 Excel 失敗：$error')));
      return;
    }

    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Excel 已匯出')));
  }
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
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    this.onPressed,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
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
        ),
      ),
    );
  }
}

class _ExportBadge extends StatelessWidget {
  const _ExportBadge({
    super.key,
    required this.icon,
    required this.label,
    this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF1F5F5),
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(9),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: const Color(0xFF176B72)),
              const SizedBox(width: 5),
              Text(label, style: const TextStyle(fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }
}
