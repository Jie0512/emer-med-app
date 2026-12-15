import 'dart:typed_data';

import 'package:excel/excel.dart';

import '../models/emergency_patient.dart';
import 'emergency_oie_export.dart';

class EmergencyExcelExport {
  static Uint8List build({
    required String patientName,
    required EmergencyEpisode? episode,
    required List<EmergencyRecord> records,
    Map<String, dynamic>? initialAssessment,
    Map<String, dynamic>? outcomeAssessment,
    Map<String, dynamic>? emergencyLog,
  }) {
    final workbook = Excel.createExcel();
    workbook.rename('Sheet1', '急救摘要');
    final summary = workbook['急救摘要'];
    summary.appendRow([TextCellValue('欄位'), TextCellValue('內容')]);
    summary.appendRow([TextCellValue('病患'), TextCellValue(patientName)]);
    summary.appendRow([
      TextCellValue('急救開始時間'),
      TextCellValue(_formatDateTime(episode?.startTime)),
    ]);
    summary.appendRow([
      TextCellValue('急救結束時間'),
      TextCellValue(_formatDateTime(episode?.endTime)),
    ]);
    summary.appendRow([
      TextCellValue('急救結果'),
      TextCellValue(episode?.outcome ?? ''),
    ]);
    summary.appendRow([
      TextCellValue('OIE 紀錄'),
      TextCellValue(
        EmergencyOieExport.build(
          episode: episode,
          records: records,
          initialAssessment: initialAssessment,
          outcomeAssessment: outcomeAssessment,
          emergencyLog: emergencyLog,
        ),
      ),
    ]);

    final details = workbook['急救紀錄'];
    details.appendRow([
      TextCellValue('時間'),
      TextCellValue('分類'),
      TextCellValue('紀錄'),
      TextCellValue('劑量'),
      TextCellValue('單位'),
    ]);
    final orderedRecords = [...records]
      ..sort((left, right) => left.timestamp.compareTo(right.timestamp));
    for (final record in orderedRecords) {
      details.appendRow([
        TextCellValue(_formatDateTime(record.timestamp)),
        TextCellValue(record.category),
        TextCellValue(record.title),
        if (record.dosage == null) null else DoubleCellValue(record.dosage!),
        TextCellValue(record.dosage == null ? '' : record.dosageUnit),
      ]);
    }

    final bytes = workbook.save();
    if (bytes == null || bytes.isEmpty) {
      throw StateError('無法產生 Excel 檔案');
    }
    return Uint8List.fromList(bytes);
  }

  static String fileName(String patientName, DateTime? startTime) {
    final safePatientName = patientName
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .trim();
    final date = startTime == null ? DateTime.now() : startTime.toLocal();
    final datePart =
        '${date.year.toString().padLeft(4, '0')}'
        '${date.month.toString().padLeft(2, '0')}'
        '${date.day.toString().padLeft(2, '0')}';
    return '急救紀錄_${safePatientName.isEmpty ? '病患' : safePatientName}_$datePart';
  }

  static String _formatDateTime(DateTime? time) {
    if (time == null) return '';
    final localTime = time.toLocal();
    return '${localTime.year.toString().padLeft(4, '0')}/'
        '${localTime.month.toString().padLeft(2, '0')}/'
        '${localTime.day.toString().padLeft(2, '0')} '
        '${localTime.hour.toString().padLeft(2, '0')}:'
        '${localTime.minute.toString().padLeft(2, '0')}:'
        '${localTime.second.toString().padLeft(2, '0')}';
  }
}
