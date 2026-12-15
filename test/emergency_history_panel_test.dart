import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emer_med_app/models/emergency_patient.dart';
import 'package:emer_med_app/widgets/emergency/emergency_history_panel.dart';

void main() {
  testWidgets('Excel button saves a workbook and confirms the export', (
    tester,
  ) async {
    String? savedName;
    Uint8List? savedBytes;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 700,
            child: EmergencyHistoryPanel(
              patientName: '測試病人',
              records: [
                EmergencyRecord(
                  timestamp: DateTime(2026, 12, 15, 10),
                  title: '心外按壓',
                  category: '急救措施',
                ),
              ],
              saveExcelFile: ({required name, required bytes}) async {
                savedName = name;
                savedBytes = bytes;
                return 'saved.xlsx';
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('excel-export-button')));
    await tester.pumpAndSettle();

    expect(savedName, startsWith('急救紀錄_測試病人_'));
    expect(Excel.decodeBytes(savedBytes!).tables.keys, contains('急救紀錄'));
    expect(find.text('Excel 已匯出'), findsOneWidget);
  });

  testWidgets('OIE export copies the generated text to the clipboard', (
    tester,
  ) async {
    String? copiedText;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copiedText =
            (call.arguments as Map<Object?, Object?>)['text'] as String?;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 700,
            child: EmergencyHistoryPanel(
              patientName: '測試病人',
              records: const [],
              selectedEpisode: EmergencyEpisode(
                id: 1,
                startTime: DateTime(2026, 12, 15, 14, 34, 47),
              ),
              initialAssessment: const {
                'gcs': 'E1 V1 M1',
                'pupilSize': '左2 mm +，右2 mm +',
                'hasPulse': 0,
                'heartRate': '1',
                'bloodPressure': '測不到',
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('oie-export-button')));
    await tester.pumpAndSettle();

    expect(copiedText, contains('O：GCS:E1V1M1'));
    expect(copiedText, contains('I：開始急救時間：14:34:47'));
    expect(copiedText, endsWith('沒有 E 紀錄'));
    expect(find.text('已複製到剪貼簿'), findsOneWidget);
  });

  testWidgets('episode dropdown lists visit number and time', (tester) async {
    int? selectedEpisodeId = 12;
    final episodes = [
      EmergencyEpisode(
        id: 11,
        startTime: DateTime(2026, 1, 1, 9),
        endTime: DateTime(2026, 1, 1, 9, 30),
        outcome: '恢復循環',
        isStop: 1,
      ),
      EmergencyEpisode(id: 12, startTime: DateTime(2026, 2, 1, 10), isStop: 0),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 700,
            child: EmergencyHistoryPanel(
              patientName: '測試病人',
              records: const [],
              episodes: episodes,
              selectedEpisodeId: selectedEpisodeId,
              onEpisodeSelected: (episodeId) {
                selectedEpisodeId = episodeId;
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('emergency-episode-dropdown')));
    await tester.pumpAndSettle();
    expect(find.text('第 1 次 · 2026/01/01 09:00'), findsOneWidget);
    await tester.tap(find.text('第 1 次 · 2026/01/01 09:00'));
    await tester.pumpAndSettle();
    expect(selectedEpisodeId, 11);
  });

  testWidgets('swiping an intervention requires confirmation before deletion', (
    tester,
  ) async {
    final deletedIds = <int>[];
    var deleteAllCount = 0;
    final record = EmergencyRecord(
      timestamp: DateTime(2026, 1, 1, 10),
      title: '心外按壓',
      category: '急救措施',
      serverId: 9,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 700,
            child: EmergencyHistoryPanel(
              patientName: '測試病人',
              records: [record],
              onDeleteRecord: (item) async {
                deletedIds.add(item.serverId!);
                return true;
              },
              onDeleteAll: () async {
                deleteAllCount++;
                return true;
              },
            ),
          ),
        ),
      ),
    );

    await tester.drag(find.text('心外按壓'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('確定刪除紀錄？'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(deletedIds, isEmpty);

    await tester.drag(find.text('心外按壓'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('確定刪除'));
    await tester.pumpAndSettle();
    expect(deletedIds, [9]);

    await tester.tap(
      find.byKey(const ValueKey('delete-all-emergency-records')),
    );
    await tester.pumpAndSettle();
    expect(find.text('確定刪除全部急救紀錄？'), findsOneWidget);
    await tester.tap(find.text('確定刪除'));
    await tester.pumpAndSettle();
    expect(deleteAllCount, 1);
  });
}
