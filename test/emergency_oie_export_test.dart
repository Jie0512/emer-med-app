import 'package:flutter_test/flutter_test.dart';

import 'package:emer_med_app/models/emergency_patient.dart';
import 'package:emer_med_app/services/emergency_oie_export.dart';

void main() {
  test('formats O, doctor calls, merged I, and an empty E section', () {
    final text = EmergencyOieExport.build(
      episode: EmergencyEpisode(
        id: 1,
        startTime: DateTime(2026, 12, 15, 14, 34, 47),
      ),
      emergencyLog: {
        'residentCall': '1',
        'residentCallTime': '2026-12-15T06:23:00Z',
        'anesthesiologistCall': '1',
        'anesthesiologistCallTime': '2026-12-15T06:24:00Z',
      },
      initialAssessment: {
        'gcs': 'E1 V1 M1',
        'pupilSize': '左2 mm +，右2 mm +',
        'hasPulse': 0,
        'heartbeat': null,
        'heartRate': '1',
        'bloodPressure': '測不到',
      },
      records: [
        EmergencyRecord(
          timestamp: DateTime(2026, 12, 15, 14, 35, 10),
          title: '同步電擊（33 焦耳，1 次）',
          category: '急救措施',
        ),
        EmergencyRecord(
          timestamp: DateTime(2026, 12, 15, 14, 36, 10),
          title: '同步電擊（1000 焦耳，1 次）',
          category: '急救措施',
        ),
        EmergencyRecord(
          timestamp: DateTime(2026, 12, 15, 14, 34, 55),
          title: 'Epinephrine',
          category: '藥物',
          dosage: 8,
        ),
        EmergencyRecord(
          timestamp: DateTime(2026, 12, 15, 14, 34, 50),
          title: '心外按摩',
          category: '急救措施',
        ),
        EmergencyRecord(
          timestamp: DateTime(2026, 12, 15, 14, 35, 55),
          title: 'Epinephrine',
          category: '藥物',
          dosage: 8,
        ),
        EmergencyRecord(
          timestamp: DateTime(2026, 12, 15, 14, 35, 12),
          title: 'Epinephrine',
          category: '藥物',
          dosage: 5,
        ),
        EmergencyRecord(
          timestamp: DateTime(2026, 12, 15, 14, 34, 47),
          title: '急救開始情形',
          category: '系統紀錄',
        ),
        EmergencyRecord(
          timestamp: DateTime(2026, 12, 15, 14, 34, 48),
          title: '住院醫師呼叫 14:23:00',
          category: '通報',
        ),
      ],
    );

    expect(
      text,
      'O：GCS:E1V1M1，pupil size：2mm/2mm(+/+)，脈搏跳動：無，'
      '心律：，心跳：1，血壓：測不到\n'
      '呼叫醫師: 住院醫師: 14:23:00，麻醉科醫師: 14:24:00\n'
      'I：開始急救時間：14:34:47(1) 心外按摩 at 14:34 (2) '
      'Epinephrine 8amp at 14:34、14:35，5amp at 14:35 共21amp (3) '
      '同步電擊 33焦耳1次 at 14:35，1000焦耳1次 at 14:36\n'
      '沒有 E 紀錄',
    );
  });

  test('formats an E assessment and end date', () {
    final text = EmergencyOieExport.build(
      episode: EmergencyEpisode(
        id: 1,
        startTime: DateTime(2026, 12, 15, 14, 34),
        endTime: DateTime(2026, 12, 15, 14, 38, 9),
        outcome: '恢復循環',
      ),
      records: const [],
      outcomeAssessment: {
        'hasPulse': 1,
        'heartRate': '80',
        'bloodPressure': '120/80',
        'destination': '留原病房',
      },
    );

    expect(
      text,
      contains(
        'E：急救結果：恢復循環，急救結束時間：2026/12/15 14:38:09，'
        '脈搏跳動：有，心跳：80，血壓：120/80，急救後去處：留原病房。',
      ),
    );
  });

  test('formats pupil reactions and preserves unavailable values', () {
    final text = EmergencyOieExport.build(
      episode: null,
      records: const [],
      initialAssessment: {
        'gcs': 'E1 V2 M3',
        'pupilSize': '左3 mm ±，右2 mm -',
        'hasPulse': 0,
        'heartbeat': '',
        'heartRate': '測不到',
        'bloodPressure': '',
      },
    );

    expect(
      text,
      startsWith(
        'O：GCS:E1V2M3，pupil size：3mm/2mm(±/-)，脈搏跳動：無，'
        '心律：，心跳：測不到，血壓：',
      ),
    );
    expect(text, contains('I：開始急救時間：'));
    expect(text, endsWith('沒有 E 紀錄'));
  });
}
