import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emer_med_app/models/emergency_patient.dart';
import 'package:emer_med_app/services/emergency_excel_export.dart';

void main() {
  test('builds an Excel workbook with a summary and chronological records', () {
    final bytes = EmergencyExcelExport.build(
      patientName: '測試病人',
      episode: EmergencyEpisode(
        id: 8,
        startTime: DateTime(2026, 12, 15, 10),
        endTime: DateTime(2026, 12, 15, 10, 30),
        outcome: '恢復循環',
      ),
      records: [
        EmergencyRecord(
          timestamp: DateTime(2026, 12, 15, 10, 5),
          title: 'Epinephrine',
          category: '藥物',
          dosage: 2.5,
          dosageUnit: 'mg',
        ),
        EmergencyRecord(
          timestamp: DateTime(2026, 12, 15, 10, 2),
          title: '心外按壓',
          category: '急救措施',
        ),
      ],
      initialAssessment: {'gcs': 'E1V1M1'},
    );

    final workbook = Excel.decodeBytes(bytes);
    expect(workbook.tables.keys, containsAll(['急救摘要', '急救紀錄']));

    final summaryRows = workbook.tables['急救摘要']!.rows;
    expect(_cellText(summaryRows[1][1]), '測試病人');
    expect(_cellText(summaryRows[5][1]), contains('O：GCS:E1V1M1'));

    final recordRows = workbook.tables['急救紀錄']!.rows;
    expect(_cellText(recordRows[1][2]), '心外按壓');
    expect(_cellText(recordRows[2][2]), 'Epinephrine');
    expect((recordRows[2][3]!.value as DoubleCellValue).value, 2.5);
    expect(_cellText(recordRows[2][4]), 'mg');
  });

  test('builds a file-safe filename with the incident date', () {
    expect(
      EmergencyExcelExport.fileName('病人/甲', DateTime(2026, 12, 15)),
      '急救紀錄_病人_甲_20261215',
    );
  });
}

String _cellText(Data? cell) {
  final value = cell?.value;
  return switch (value) {
    TextCellValue() => value.value.text ?? '',
    null => '',
    _ => value.toString(),
  };
}
