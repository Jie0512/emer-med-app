import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emer_med_app/models/emergency_patient.dart';
import 'package:emer_med_app/widgets/emergency/emergency_history_panel.dart';

void main() {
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
