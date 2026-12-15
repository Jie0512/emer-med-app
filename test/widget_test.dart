import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:emer_med_app/main.dart';
import 'package:emer_med_app/models/emergency_patient.dart';
import 'package:emer_med_app/services/api_service.dart';
import 'package:emer_med_app/widgets/emergency/emergency_history_panel.dart';
import 'package:emer_med_app/widgets/emergency/patient_time_panel.dart';

Future<List<http.Request>> pumpApp(
  WidgetTester tester, {
  Future<void> Function()? epinephrineReminderSound,
  bool clearPreferences = true,
}) async {
  if (clearPreferences) SharedPreferences.setMockInitialValues({});
  var nextPatientId = 1;
  var nextEmergencyLogId = 1;
  var nextInterventionId = 1;
  final requests = <http.Request>[];
  final emergencyLogs = <int, Map<String, dynamic>>{};
  final interventions = <int, List<Map<String, dynamic>>>{};
  final api = ApiService(
    client: MockClient((request) async {
      requests.add(request);
      final path = request.url.path;
      if (request.method == 'GET' && path == '/api/patients') {
        return _jsonResponse([]);
      }
      if (request.method == 'POST' && path == '/api/patients') {
        final patient = jsonDecode(request.body) as Map<String, dynamic>;
        return _jsonResponse({'id': nextPatientId++, ...patient}, 201);
      }
      if (request.method == 'POST' && path == '/api/emergency-logs') {
        final emergencyLogId = nextEmergencyLogId++;
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        emergencyLogs[emergencyLogId] = {
          'id': emergencyLogId,
          'patientId': body['patientId'],
          'startTime': body['startTime'],
          'endTime': null,
          'outcome': null,
          'isStop': 0,
        };
        return _jsonResponse({'id': emergencyLogId}, 201);
      }
      if (request.method == 'GET') {
        final segments = path.split('/');
        if (segments.length == 5 &&
            segments[1] == 'api' &&
            segments[2] == 'patients' &&
            segments[4] == 'emergency-logs') {
          final patientId = int.parse(segments[3]);
          final records =
              emergencyLogs.values
                  .where((log) => log['patientId'] == patientId)
                  .map((log) => Map<String, dynamic>.from(log))
                  .toList()
                ..sort(
                  (left, right) =>
                      (left['id'] as int).compareTo(right['id'] as int),
                );
          return _jsonResponse(records);
        }
      }
      if (request.method == 'POST' && path.endsWith('/log-i')) {
        final emergencyLogId = int.parse(path.split('/')[3]);
        final intervention = jsonDecode(request.body) as Map<String, dynamic>;
        final savedIntervention = {'id': nextInterventionId++, ...intervention};
        interventions
            .putIfAbsent(emergencyLogId, () => [])
            .add(savedIntervention);
        return _jsonResponse(savedIntervention, 201);
      }
      if (request.method == 'GET' && path.endsWith('/complete')) {
        final emergencyLogId = int.parse(path.split('/')[3]);
        return _jsonResponse({'emergencyLog': emergencyLogs[emergencyLogId]});
      }
      if (request.method == 'GET' && path.endsWith('/log-i')) {
        final emergencyLogId = int.parse(path.split('/')[3]);
        return _jsonResponse(interventions[emergencyLogId] ?? []);
      }
      if (request.method == 'DELETE') {
        final pathSegments = path.split('/');
        if (pathSegments.length == 6 && pathSegments[4] == 'log-i') {
          final emergencyLogId = int.parse(pathSegments[3]);
          final interventionId = int.parse(pathSegments[5]);
          interventions[emergencyLogId]?.removeWhere(
            (intervention) => intervention['id'] == interventionId,
          );
        } else if (pathSegments.length == 4 &&
            pathSegments[2] == 'emergency-logs') {
          final emergencyLogId = int.parse(pathSegments[3]);
          interventions.remove(emergencyLogId);
          emergencyLogs.remove(emergencyLogId);
        }
        return http.Response('', 204);
      }
      if (request.method == 'PUT' && path.endsWith('/end')) {
        final emergencyLogId = int.parse(path.split('/')[3]);
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        emergencyLogs[emergencyLogId]?.addAll({
          'endTime': body['endTime'],
          'outcome': body['outcome'],
          'isStop': body['isStop'],
        });
        return _jsonResponse(emergencyLogs[emergencyLogId] ?? {});
      }
      if (request.method == 'PUT' && path.startsWith('/api/patients/')) {
        final patient = jsonDecode(request.body) as Map<String, dynamic>;
        return _jsonResponse({
          'id': int.parse(path.split('/').last),
          ...patient,
        });
      }
      return _jsonResponse({});
    }),
  );
  await tester.pumpWidget(
    EmerMedApp(
      apiService: api,
      barcodeScanner: (_) async => 'TEST-$nextPatientId',
      epinephrineReminderSound: epinephrineReminderSound,
    ),
  );
  return requests;
}

http.Response _jsonResponse(Object body, [int statusCode = 200]) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

Future<void> addTestPatient(WidgetTester tester, String name) async {
  final existingTiles = find
      .byWidgetPredicate(
        (widget) =>
            widget.key is ValueKey<String> &&
            (widget.key as ValueKey<String>).value.startsWith('patient-tile-'),
      )
      .evaluate()
      .length;
  final defaultName = '病人${existingTiles + 1}';
  final addPatientTooltip = find.byTooltip('新增病人');
  if (addPatientTooltip.evaluate().isNotEmpty) {
    await tester.tap(addPatientTooltip);
  } else if (find.text('新增病人').evaluate().isNotEmpty) {
    await tester.tap(find.text('新增病人'));
  } else {
    await tester.tap(find.byTooltip('管理病人'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('新增病人'));
  }
  await tester.pumpAndSettle();
  expect(find.text(defaultName), findsWidgets);

  final patientTile = find.byKey(ValueKey('patient-tile-$defaultName'));
  if (patientTile.evaluate().isNotEmpty) {
    await tester.ensureVisible(patientTile);
    await tester.tap(
      find.descendant(of: patientTile, matching: find.byIcon(Icons.more_vert)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('編輯'));
  } else {
    await tester.tap(find.byTooltip('管理病人'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('編輯選取病人'));
  }
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField).first, name);
  await tester.tap(find.widgetWithText(FilledButton, '儲存'));
  await tester.pumpAndSettle();
  tester
      .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
      .hideCurrentSnackBar();
  await tester.pumpAndSettle();
}

Future<void> startEmergency(WidgetTester tester) async {
  await tester.tap(find.text('急救開始情形').first);
  await tester.pumpAndSettle();
  expect(
    find.byKey(const ValueKey('emergency-start-dialog-title')),
    findsOneWidget,
  );
  expect(find.byKey(const ValueKey('emergency-start-confirm')), findsOneWidget);
  await tester.tap(find.byKey(const ValueKey('emergency-start-confirm')));
  await tester.pumpAndSettle();
}

Future<void> openSettings(WidgetTester tester) async {
  final settingsButton = find.byIcon(Icons.settings_outlined);
  await tester.ensureVisible(settingsButton);
  await tester.tap(settingsButton);
  await tester.pumpAndSettle();
}

Future<void> addCustomTreatment(
  WidgetTester tester, {
  required String name,
  required String template,
}) async {
  await tester.tap(find.text('新增處置項目'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const ValueKey('treatment-name')), name);
  await tester.enterText(
    find.byKey(const ValueKey('treatment-template')),
    template,
  );
  tester.testTextInput.hide();
  await tester.pumpAndSettle();
  final saveButton = find.byKey(const ValueKey('treatment-save'));
  await tester.ensureVisible(saveButton);
  await tester.tap(saveButton);
  await tester.pumpAndSettle();
  expect(find.byKey(const ValueKey('custom-treatment-dialog')), findsNothing);
}

void main() {
  testWidgets('patient panel clock updates every second and disposes timer', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 140,
            child: PatientTimePanel(
              compact: true,
              patients: const [
                EmergencyPatient(
                  id: 'patient-1',
                  name: '病人 01',
                  barcode: 'P-01',
                ),
              ],
              selectedPatientId: 'patient-1',
              onPatientSelected: (_) {},
              onAddPatient: () {},
              onScanPatientBarcode: (_) {},
              onEditPatient: (_) {},
              onDeletePatient: (_) {},
              nurse: null,
              onScanNurse: () {},
              onEditNurse: (_) {},
            ),
          ),
        ),
      ),
    );

    final clockFinder = find.byWidgetPredicate(
      (widget) =>
          widget is Text &&
          RegExp(r'^\d{2}:\d{2}:\d{2}$').hasMatch(widget.data ?? ''),
    );
    final initialTime = tester.widget<Text>(clockFinder).data;

    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 1)),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(tester.widget<Text>(clockFinder).data, isNot(initialTime));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('emergency timers remain independent for each patient', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester);
    await addTestPatient(tester, '測試病人甲');
    await addTestPatient(tester, '測試病人乙');

    final controlBand = find.byKey(
      const ValueKey('fixed-resuscitation-controls'),
    );
    final timer = find.descendant(
      of: controlBand,
      matching: find.byKey(const ValueKey('emergency-elapsed-time')),
    );
    Future<void> waitForTimerTick() async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1100)),
      );
      await tester.pump(const Duration(seconds: 1));
    }

    expect(tester.widget<Text>(timer).data, '00:00:00');
    await tester.pump(const Duration(seconds: 3));
    expect(tester.widget<Text>(timer).data, '00:00:00');

    await startEmergency(tester);
    await waitForTimerTick();
    final patientBTime = tester.widget<Text>(timer).data;
    expect(patientBTime, isNot('00:00:00'));

    await tester.tap(find.text('測試病人甲').first);
    await tester.pump();
    expect(tester.widget<Text>(timer).data, '00:00:00');
    await waitForTimerTick();
    expect(tester.widget<Text>(timer).data, '00:00:00');

    await startEmergency(tester);
    await waitForTimerTick();
    final patientOneTime = tester.widget<Text>(timer).data;
    expect(patientOneTime, isNot('00:00:00'));

    await tester.tap(find.text('恢復循環'));
    await tester.pump();
    final pausedPatientOneTime = tester.widget<Text>(timer).data;
    expect(pausedPatientOneTime, patientOneTime);
    expect(
      find.descendant(of: controlBand, matching: find.text('急救開始情形')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: controlBand, matching: find.byType(Text)),
      findsWidgets,
    );

    await waitForTimerTick();
    expect(tester.widget<Text>(timer).data, pausedPatientOneTime);

    await tester.tap(find.text('測試病人乙').first);
    await tester.pump();
    final resumedPatientTwoTime = tester.widget<Text>(timer).data;
    expect(resumedPatientTwoTime, isNot(patientBTime));
    await tester.tap(find.text('死亡'));
    await tester.pump();
    final pausedPatientTwoTime = tester.widget<Text>(timer).data;
    expect(
      find.descendant(of: controlBand, matching: find.text('急救開始情形')),
      findsOneWidget,
    );
    await waitForTimerTick();
    expect(tester.widget<Text>(timer).data, pausedPatientTwoTime);
    expect(tester.takeException(), isNull);
  });

  testWidgets('emergency timer resets when starting a new episode', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester);
    await addTestPatient(tester, '重置計時測試病人');
    final timer = find.byKey(const ValueKey('emergency-elapsed-time'));

    Future<void> waitForTimerTick() async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1100)),
      );
      await tester.pump(const Duration(seconds: 1));
    }

    await startEmergency(tester);
    await waitForTimerTick();
    expect(tester.widget<Text>(timer).data, isNot('00:00:00'));

    await tester.tap(find.text('恢復循環'));
    await tester.pumpAndSettle();
    final completedTime = tester.widget<Text>(timer).data;
    expect(completedTime, isNot('00:00:00'));

    await startEmergency(tester);
    expect(tester.widget<Text>(timer).data, '00:00:00');
    await waitForTimerTick();
    expect(tester.widget<Text>(timer).data, isNot('00:00:00'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard starts without demo patients and offers add patient', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.text('目前沒有病人'), findsOneWidget);
    expect(find.byTooltip('管理病人'), findsOneWidget);
    expect(find.text('病人 01'), findsNothing);
    expect(find.text('病人 02'), findsNothing);
    expect(find.text('病人 03'), findsNothing);
    expect(find.byIcon(Icons.qr_code_scanner), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('patient selection scopes emergency records to that patient', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester);

    await addTestPatient(tester, '測試病人甲');
    await addTestPatient(tester, '測試病人乙');

    await tester.tap(find.text('測試病人甲').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('history-drawer-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('測試病人甲 急救紀錄'), findsOneWidget);
    expect(find.text('尚無急救紀錄'), findsOneWidget);

    await tester.tap(find.text('心外按壓').first);
    await tester.pumpAndSettle();
    expect(find.text('1 筆'), findsOneWidget);
    expect(find.textContaining('最近：心外按壓'), findsOneWidget);

    await tester.tap(find.text('測試病人乙').first);
    await tester.pumpAndSettle();
    expect(find.text('測試病人乙 急救紀錄'), findsOneWidget);
    expect(find.text('0 筆'), findsOneWidget);
    expect(find.text('尚無急救紀錄'), findsOneWidget);

    await tester.tap(find.text('同步電擊').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('treatment-value-energy')),
      '120',
    );
    await tester.enterText(
      find.byKey(const ValueKey('treatment-value-times')),
      '1',
    );
    await tester.tap(find.byKey(const ValueKey('treatment-value-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('1 筆'), findsOneWidget);
    expect(find.textContaining('最近：同步電擊'), findsOneWidget);

    await tester.tap(find.text('測試病人甲').first);
    await tester.pumpAndSettle();
    expect(find.text('1 筆'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('patient can be added from the patient panel', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester);
    await addTestPatient(tester, '新病人');

    expect(find.text('新病人'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('history-drawer-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('新病人 急救紀錄'), findsOneWidget);
    expect(find.text('尚無急救紀錄'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('patients start numbered and can be named and scanned later', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final requests = await pumpApp(tester);
    final addPatientButton = find.text('新增病人');
    await tester.tap(addPatientButton);
    await tester.pumpAndSettle();
    expect(find.text('病人1'), findsOneWidget);

    await tester.ensureVisible(addPatientButton);
    await tester.tap(addPatientButton);
    await tester.pumpAndSettle();
    expect(find.text('病人2'), findsOneWidget);

    final createdPatients = requests
        .where(
          (request) =>
              request.method == 'POST' && request.url.path == '/api/patients',
        )
        .map((request) => jsonDecode(request.body) as Map<String, dynamic>)
        .toList();
    expect(createdPatients, [
      {'name': '病人1', 'barcode': null},
      {'name': '病人2', 'barcode': null},
    ]);

    final firstPatientTile = find.byKey(const ValueKey('patient-tile-病人1'));
    await tester.ensureVisible(firstPatientTile);
    await tester.tap(
      find.descendant(
        of: firstPatientTile,
        matching: find.byIcon(Icons.more_vert),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('掃描病人條碼'));
    await tester.pumpAndSettle();

    final barcodeUpdate = requests
        .where(
          (request) =>
              request.method == 'PUT' && request.url.path == '/api/patients/1',
        )
        .map((request) => jsonDecode(request.body) as Map<String, dynamic>)
        .first;
    expect(barcodeUpdate, {'name': '病人1', 'barcode': 'TEST-3'});

    await tester.tap(
      find.descendant(
        of: firstPatientTile,
        matching: find.byIcon(Icons.more_vert),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('編輯'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('edit-patient-name-1')),
      '王小明',
    );
    await tester.tap(find.byKey(const ValueKey('edit-patient-save-1')));
    await tester.pumpAndSettle();
    expect(find.text('王小明'), findsOneWidget);

    final nameUpdate = requests
        .where(
          (request) =>
              request.method == 'PUT' && request.url.path == '/api/patients/1',
        )
        .map((request) => jsonDecode(request.body) as Map<String, dynamic>)
        .last;
    expect(nameUpdate, {'name': '王小明', 'barcode': 'TEST-3'});
    expect(tester.takeException(), isNull);
  });

  testWidgets('medication is recorded only after dosage confirmation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final requests = await pumpApp(tester);
    await addTestPatient(tester, '給藥測試病人');
    await startEmergency(tester);

    final medicationButton = find.byKey(
      const ValueKey('action-藥物-Epinephrine'),
    );
    await tester.ensureVisible(medicationButton);
    await tester.tap(medicationButton);
    await tester.pumpAndSettle();
    expect(find.text('藥物: Epinephrine'), findsOneWidget);
    expect(find.text('amp'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('medication-dosage-value')),
      findsOneWidget,
    );
    expect(
      requests.where(
        (request) =>
            request.method == 'POST' && request.url.path.endsWith('/log-i'),
      ),
      isEmpty,
    );

    await tester.tap(find.byKey(const ValueKey('medication-cancel')));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 筆紀錄'), findsOneWidget);
    expect(
      requests.where(
        (request) =>
            request.method == 'POST' && request.url.path.endsWith('/log-i'),
      ),
      isEmpty,
    );

    await tester.ensureVisible(medicationButton);
    await tester.tap(medicationButton);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('medication-key-1')));
    await tester.tap(find.byKey(const ValueKey('medication-key-.')));
    await tester.tap(find.byKey(const ValueKey('medication-key-5')));
    await tester.tap(find.byKey(const ValueKey('medication-confirm')));
    await tester.pumpAndSettle();

    final interventionRequest = requests.singleWhere(
      (request) =>
          request.method == 'POST' && request.url.path.endsWith('/log-i'),
    );
    final intervention =
        jsonDecode(interventionRequest.body) as Map<String, dynamic>;
    expect(intervention['dosage'], 1.5);
    expect(intervention['logTemplate'], '藥物: Epinephrine');
    expect(find.textContaining('2 筆紀錄'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('history-drawer-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('劑量：1.5 amp'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('stopping Epinephrine reminders disables future countdowns', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var reminderSoundCount = 0;
    final requests = await pumpApp(
      tester,
      epinephrineReminderSound: () async {
        reminderSoundCount++;
      },
    );
    await addTestPatient(tester, 'Epinephrine 提醒測試病人');
    await startEmergency(tester);

    final medicationButton = find.byKey(
      const ValueKey('action-藥物-Epinephrine'),
    );
    await tester.ensureVisible(medicationButton);
    await tester.tap(medicationButton);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('medication-confirm')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('epinephrine-countdown')), findsOneWidget);
    await tester.pump(const Duration(minutes: 3));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('epinephrine-reminder-dialog')),
      findsOneWidget,
    );
    expect(find.textContaining('第 2 次'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey('epinephrine-reminder-dosage')),
          )
          .controller!
          .text,
      '1',
    );
    expect(reminderSoundCount, greaterThan(0));
    final initialReminderSoundCount = reminderSoundCount;
    await tester.pump(const Duration(seconds: 5));
    expect(reminderSoundCount, greaterThan(initialReminderSoundCount));

    await tester.tap(find.byKey(const ValueKey('epinephrine-reminder-stop')));
    await tester.pumpAndSettle();
    final stoppedReminderSoundCount = reminderSoundCount;
    await tester.pump(const Duration(seconds: 5));
    expect(reminderSoundCount, stoppedReminderSoundCount);
    await tester.pump(const Duration(minutes: 3));
    expect(
      find.byKey(const ValueKey('epinephrine-reminder-dialog')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('epinephrine-countdown')), findsNothing);
    expect(
      requests.where(
        (request) =>
            request.method == 'POST' && request.url.path.endsWith('/log-i'),
      ),
      hasLength(1),
    );

    await tester.ensureVisible(medicationButton);
    await tester.tap(medicationButton);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('medication-confirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('epinephrine-countdown')), findsOneWidget);

    await tester.pump(const Duration(minutes: 3));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('epinephrine-reminder-dialog')),
      findsOneWidget,
    );
    expect(find.textContaining('第 3 次'), findsOneWidget);
    expect(
      requests.where(
        (request) =>
            request.method == 'POST' && request.url.path.endsWith('/log-i'),
      ),
      hasLength(2),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('ending emergency stops Epinephrine countdown', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final requests = await pumpApp(tester);
    await addTestPatient(tester, 'Epinephrine 結束流程測試病人');
    await startEmergency(tester);

    final medicationButton = find.byKey(
      const ValueKey('action-藥物-Epinephrine'),
    );
    await tester.ensureVisible(medicationButton);
    await tester.tap(medicationButton);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('medication-confirm')));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(minutes: 3));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('epinephrine-reminder-dialog')),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey('epinephrine-reminder-confirm')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('epinephrine-countdown')), findsOneWidget);

    final outcomeButton = find.text('恢復循環');
    await tester.ensureVisible(outcomeButton);
    await tester.tap(outcomeButton);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('epinephrine-countdown')), findsNothing);

    await tester.pump(const Duration(minutes: 3));
    expect(
      find.byKey(const ValueKey('epinephrine-reminder-dialog')),
      findsNothing,
    );
    expect(
      requests.where(
        (request) =>
            request.method == 'POST' && request.url.path.endsWith('/log-i'),
      ),
      hasLength(2),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('other medication accepts a custom name, dosage, and unit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final requests = await pumpApp(tester);
    await addTestPatient(tester, '其他藥物測試病人');
    await startEmergency(tester);

    final otherButton = find.byKey(const ValueKey('action-藥物-其他'));
    await tester.ensureVisible(otherButton);
    await tester.tap(otherButton);
    await tester.pumpAndSettle();
    expect(find.text('其他（請手動輸入）'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey('custom-medication-unit')),
          )
          .controller!
          .text,
      'amp',
    );

    await tester.tap(find.byKey(const ValueKey('custom-medication-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('請輸入藥物名稱'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('custom-medication-name')),
      '自訂藥物',
    );
    await tester.enterText(
      find.byKey(const ValueKey('custom-medication-dosage')),
      '2.5',
    );
    await tester.enterText(
      find.byKey(const ValueKey('custom-medication-unit')),
      'mg',
    );
    await tester.tap(find.byKey(const ValueKey('custom-medication-confirm')));
    await tester.pumpAndSettle();

    final intervention = jsonDecode(
      requests
          .singleWhere(
            (request) =>
                request.method == 'POST' && request.url.path.endsWith('/log-i'),
          )
          .body,
    ) as Map<String, dynamic>;
    expect(intervention['dosage'], 2.5);
    expect(intervention['logTemplate'], '藥物: 自訂藥物（單位：mg）');

    await tester.tap(find.byKey(const ValueKey('history-drawer-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('自訂藥物'), findsOneWidget);
    expect(find.text('劑量：2.5 mg'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'initial vital signs dialog records heart rate and blood pressure',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final requests = await pumpApp(tester);
      await addTestPatient(tester, '生命徵象測試病人');
      await startEmergency(tester);
      await tester.tap(find.text('新增血壓 / 心跳'));
      await tester.pumpAndSettle();

      expect(find.text('新增血壓心跳紀錄'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('heart-rate-undetectable')));
      await tester.enterText(
        find.byKey(const ValueKey('blood-pressure-systolic')),
        '120',
      );
      await tester.enterText(
        find.byKey(const ValueKey('blood-pressure-diastolic')),
        '80',
      );
      await tester.tap(find.byKey(const ValueKey('vital-signs-confirm')));
      await tester.pumpAndSettle();

      final request = requests
          .where(
            (request) =>
                request.method == 'PUT' &&
                request.url.path.endsWith('/initial-assessment'),
          )
          .last;
      final assessment = jsonDecode(request.body) as Map<String, dynamic>;
      expect(assessment['heartRate'], '測不到');
      expect(assessment['bloodPressure'], '120/80');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('starting emergency saves the initial assessment dialog values', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final requests = await pumpApp(tester);
    await addTestPatient(tester, '急救開始測試病人');
    await tester.tap(find.text('急救開始情形'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('emergency-start-dialog-title')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('first-monitor-rhythm')));
    await tester.pumpAndSettle();
    for (final rhythm in [
      'sinus rhythm',
      'VT',
      'Pulseless VT',
      'VF',
      'AF',
      'PSVT',
      'AV block',
      'PEA',
      'Asystole',
      'Bradycardia',
      'Tachycardia',
      '其他',
    ]) {
      expect(
        find.text(rhythm),
        rhythm == '其他' ? findsNWidgets(2) : findsOneWidget,
      );
    }
    await tester.tap(find.text('sinus rhythm'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('left-pupil-size')), '3');
    await tester.enterText(
      find.byKey(const ValueKey('right-pupil-size')),
      '4.5',
    );
    await tester.tap(find.byKey(const ValueKey('right-pupil-response')));
    await tester.pumpAndSettle();
    for (final symbol in ['+', '-', '±']) {
      expect(find.text(symbol), findsWidgets);
    }
    await tester.tap(find.text('±').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('breathing-measurable')));
    await tester.enterText(find.byKey(const ValueKey('breathing-value')), '16');
    await tester.tap(find.byKey(const ValueKey('spo2-measurable')));
    await tester.enterText(find.byKey(const ValueKey('spo2-value')), '98');
    await tester.tap(
      find.byKey(const ValueKey('initial-heart-rate-measurable')),
    );
    await tester.enterText(
      find.byKey(const ValueKey('initial-heart-rate-value')),
      '82',
    );
    await tester.tap(find.byKey(const ValueKey('blood-pressure-measurable')));
    await tester.enterText(
      find.byKey(const ValueKey('blood-pressure-systolic')),
      '120',
    );
    await tester.enterText(
      find.byKey(const ValueKey('blood-pressure-diastolic')),
      '80',
    );
    await tester.tap(find.byKey(const ValueKey('pulse-present')));
    await tester.tap(find.byKey(const ValueKey('emergency-start-confirm')));
    await tester.pumpAndSettle();

    final createRequest = requests.singleWhere(
      (request) =>
          request.method == 'POST' && request.url.path == '/api/emergency-logs',
    );
    expect(jsonDecode(createRequest.body), containsPair('patientId', 1));
    final assessmentRequest = requests.singleWhere(
      (request) =>
          request.method == 'PUT' &&
          request.url.path.endsWith('/initial-assessment'),
    );
    final assessment =
        jsonDecode(assessmentRequest.body) as Map<String, dynamic>;
    expect(assessment['gcs'], 'E1 V1 M1');
    expect(assessment['pupilSize'], '左3 mm +，右4.5 mm ±');
    expect(assessment['breathe'], '16');
    expect(assessment['spo2'], '98');
    expect(assessment['heartRate'], '82');
    expect(assessment['bloodPressure'], '120/80');
    expect(assessment['hasPulse'], 1);
    expect(assessment['heartbeat'], 'sinus rhythm');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'cancelling emergency start does not create a record or start timer',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final requests = await pumpApp(tester);
      await addTestPatient(tester, '取消急救測試病人');
      await tester.tap(find.text('急救開始情形'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('emergency-start-cancel')));
      await tester.pumpAndSettle();

      expect(
        requests.where(
          (request) =>
              request.method == 'POST' &&
              request.url.path == '/api/emergency-logs',
        ),
        isEmpty,
      );
      expect(
        find.byKey(const ValueKey('emergency-elapsed-time')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('emergency-elapsed-time')))
            .data,
        '00:00:00',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('emergency end dialog saves assessment and destination', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final requests = await pumpApp(tester);
    await addTestPatient(tester, '急救結束測試病人');
    await startEmergency(tester);
    await tester.tap(find.text('急救結束情形'));
    await tester.pumpAndSettle();

    expect(find.text('輸入結束情況'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('end-pulse-present')));
    await tester.tap(find.byKey(const ValueKey('end-breathing-measurable')));
    await tester.enterText(
      find.byKey(const ValueKey('end-breathing-value')),
      '18',
    );
    await tester.tap(find.byKey(const ValueKey('end-spo2-measurable')));
    await tester.enterText(find.byKey(const ValueKey('end-spo2-value')), '97');
    await tester.tap(find.byKey(const ValueKey('end-heart-rate-measurable')));
    await tester.enterText(
      find.byKey(const ValueKey('end-heart-rate-value')),
      '76',
    );
    await tester.tap(
      find.byKey(const ValueKey('end-blood-pressure-measurable')),
    );
    await tester.enterText(
      find.byKey(const ValueKey('end-blood-pressure-systolic')),
      '118',
    );
    await tester.enterText(
      find.byKey(const ValueKey('end-blood-pressure-diastolic')),
      '78',
    );
    await tester.tap(find.byKey(const ValueKey('end-monitor-rhythm')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('AF').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('emergency-destination')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ICU').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('outcome-assessment-confirm')));
    await tester.pumpAndSettle();

    final endRequest = requests.singleWhere(
      (request) => request.method == 'PUT' && request.url.path.endsWith('/end'),
    );
    expect(
      (jsonDecode(endRequest.body) as Map<String, dynamic>)['outcome'],
      'ICU',
    );
    final assessmentRequest = requests.singleWhere(
      (request) =>
          request.method == 'PUT' &&
          request.url.path.endsWith('/outcome-assessment'),
    );
    final assessment =
        jsonDecode(assessmentRequest.body) as Map<String, dynamic>;
    expect(assessment['hasPulse'], 1);
    expect(assessment['heartbeat'], 'AF');
    expect(assessment['breathe'], '18');
    expect(assessment['spo2'], '97');
    expect(assessment['heartRate'], '76');
    expect(assessment['bloodPressure'], '118/78');
    expect(assessment['destination'], 'ICU');
    expect(tester.takeException(), isNull);
  });

  testWidgets('end assessment remains available after selecting an outcome', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final requests = await pumpApp(tester);
    await addTestPatient(tester, '急救結果後評估測試病人');
    await startEmergency(tester);

    await tester.tap(find.text('恢復循環'));
    await tester.pumpAndSettle();
    final endRequests = requests.where(
      (request) =>
          request.method == 'PUT' && request.url.path.endsWith('/end'),
    );
    expect(endRequests, hasLength(1));
    expect(
      (jsonDecode(endRequests.single.body) as Map<String, dynamic>)['outcome'],
      '恢復循環',
    );

    await tester.tap(find.byIcon(Icons.flag_outlined));
    await tester.pumpAndSettle();
    expect(find.text('輸入結束情況'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('outcome-assessment-confirm')));
    await tester.pumpAndSettle();

    final outcomeAssessmentRequest = requests.lastWhere(
      (request) =>
          request.method == 'PUT' &&
          request.url.path.endsWith('/outcome-assessment'),
    );
    expect(
      (jsonDecode(outcomeAssessmentRequest.body)
          as Map<String, dynamic>)['destination'],
      '留原病房',
    );
    expect(endRequests, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('selected treatment actions collect and save their values', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final requests = await pumpApp(tester);
    await addTestPatient(tester, '處置數值測試病人');
    await startEmergency(tester);

    Future<void> enterValues(
      String treatment,
      Map<String, String> values,
    ) async {
      final button = find.byKey(ValueKey('action-急救措施-$treatment'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('請輸入數值'), findsOneWidget);
      expect(
        tester
            .getSize(find.byKey(const ValueKey('treatment-value-row')))
            .height,
        lessThan(60),
      );
      for (final entry in values.entries) {
        await tester.enterText(
          find.byKey(ValueKey('treatment-value-${entry.key}')),
          entry.value,
        );
      }
      await tester.tap(find.byKey(const ValueKey('treatment-value-confirm')));
      await tester.pumpAndSettle();
    }

    await enterValues('同步電擊', {'energy': '120', 'times': '2'});
    await enterValues('去顫電擊', {'energy': '200', 'times': '1'});
    await enterValues('Endo', {'tubeSize': '7.5', 'fixationLength': '21'});
    await enterValues('IV Fluid', {'volume': '500'});

    final interventionRequests = requests
        .where(
          (request) =>
              request.method == 'POST' && request.url.path.endsWith('/log-i'),
        )
        .map((request) => jsonDecode(request.body) as Map<String, dynamic>)
        .toList();
    expect(
      interventionRequests.map((entry) => entry['logTemplate']),
      containsAll([
        '急救措施: 同步電擊（120 焦耳，2 次）',
        '急救措施: 去顫電擊（200 焦耳，1 次）',
        '急救措施: Endo（放置 7.5 mm 氣管內管，固定 21 cm，予氧氣 Ambu Bagging）',
        '急救措施: IV Fluid（建立輸液 500 ML）',
      ]),
    );

    await tester.tap(find.byKey(const ValueKey('history-drawer-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('同步電擊（120 焦耳，2 次）'), findsOneWidget);
    expect(find.text('去顫電擊（200 焦耳，1 次）'), findsOneWidget);
    expect(
      find.text('Endo（放置 7.5 mm 氣管內管，固定 21 cm，予氧氣 Ambu Bagging）'),
      findsOneWidget,
    );
    expect(find.text('IV Fluid（建立輸液 500 ML）'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('doctor call dialog records and saves call and arrival times', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final requests = await pumpApp(tester);
    await addTestPatient(tester, '醫師呼叫測試病人');
    await startEmergency(tester);
    await tester.tap(find.text('呼叫醫師'));
    await tester.pumpAndSettle();

    expect(find.text('呼叫醫師紀錄'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('doctor-call-cancel')));
    await tester.pumpAndSettle();
    expect(
      requests.where(
        (request) =>
            request.method == 'PUT' &&
            request.url.path.endsWith('/doctor-calls'),
      ),
      isEmpty,
    );

    await tester.tap(find.text('呼叫醫師'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('doctor-call-call-resident')),
      '王醫師',
    );
    await tester.tap(
      find.byKey(const ValueKey('doctor-call-clock-call-resident')),
    );
    await tester.tap(
      find.byKey(const ValueKey('doctor-call-clock-arrive-chief')),
    );
    await tester.pumpAndSettle();
    for (final fieldKey in ['call-resident', 'arrive-chief']) {
      final timeLabel = tester.widget<Text>(
        find.byKey(ValueKey('doctor-call-time-$fieldKey')),
      );
      expect(
        find.byKey(ValueKey('doctor-call-time-$fieldKey')),
        findsOneWidget,
      );
      expect(
        timeLabel.data,
        matches(RegExp(r'^時間: \d{4}/\d{2}/\d{2} \d{2}:\d{2}:\d{2}$')),
      );
    }

    await tester.tap(find.byKey(const ValueKey('doctor-call-confirm')));
    await tester.pumpAndSettle();

    final saveRequest = requests.singleWhere(
      (request) =>
          request.method == 'PUT' && request.url.path.endsWith('/doctor-calls'),
    );
    final payload = jsonDecode(saveRequest.body) as Map<String, dynamic>;
    final calls = payload['calls'] as Map<String, dynamic>;
    final arrivals = payload['arrivals'] as Map<String, dynamic>;
    final residentCall = calls['resident'] as Map<String, dynamic>;
    final chiefArrival = arrivals['chief'] as Map<String, dynamic>;
    expect(residentCall['value'], '王醫師');
    expect(residentCall['time'], matches(RegExp(r'^\d{4}-\d\d-\d\dT')));
    expect(chiefArrival['value'], '1');
    expect(chiefArrival['time'], matches(RegExp(r'^\d{4}-\d\d-\d\dT')));

    final timelineRequest = requests.singleWhere(
      (request) =>
          request.method == 'POST' &&
          request.url.path.endsWith('/log-i') &&
          (jsonDecode(request.body) as Map<String, dynamic>)['logTemplate']
              .toString()
              .contains('呼叫'),
    );
    expect(
      (jsonDecode(timelineRequest.body) as Map<String, dynamic>)['logTemplate'],
      contains('住院醫師呼叫'),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('scanning an assigned barcode selects its existing patient', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final requests = <http.Request>[];
    final api = ApiService(
      client: MockClient((request) async {
        requests.add(request);
        if (request.method == 'GET' && request.url.path == '/api/patients') {
          if (request.url.queryParameters['barcode'] == 'P-2') {
            return _jsonResponse([
              {'id': 2, 'name': '既有病人', 'barcode': 'P-2'},
            ]);
          }
          return _jsonResponse([
            {'id': 1, 'name': '病人1', 'barcode': null},
            {'id': 2, 'name': '既有病人', 'barcode': 'P-2'},
          ]);
        }
        return _jsonResponse({});
      }),
    );
    await tester.pumpWidget(
      EmerMedApp(apiService: api, barcodeScanner: (_) async => 'P-2'),
    );
    await tester.pumpAndSettle();

    final patientTile = find.byKey(const ValueKey('patient-tile-病人1'));
    await tester.tap(
      find.descendant(of: patientTile, matching: find.byIcon(Icons.more_vert)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('掃描病人條碼'));
    await tester.pumpAndSettle();

    expect(find.text('既有病人'), findsWidgets);
    expect(
      requests.any(
        (request) =>
            request.method == 'POST' && request.url.path == '/api/patients',
      ),
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('patient can be edited and deleted from the patient panel', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester);
    await addTestPatient(tester, '原始病人');
    await tester.tap(find.byTooltip('管理病人'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('編輯'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '更新病人');
    await tester.enterText(find.byType(TextFormField).at(1), 'UPDATED-1');
    await tester.tap(find.widgetWithText(FilledButton, '儲存'));
    await tester.pumpAndSettle();

    expect(find.text('更新病人'), findsOneWidget);
    expect(find.text('原始病人'), findsNothing);

    await tester.tap(find.byTooltip('管理病人'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('刪除').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '刪除'));
    await tester.pumpAndSettle();

    expect(find.text('目前沒有病人'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard adapts to a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester);

    expect(find.text('目前沒有病人'), findsOneWidget);
    expect(find.byTooltip('管理病人'), findsOneWidget);
    expect(find.text('病人 01'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('treatment and medication grids show four buttons per row', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester);
    await addTestPatient(tester, '測試病人');

    void expectFourColumns(String category, List<String> labels) {
      final topOffsets = [
        for (final label in labels)
          tester.getTopLeft(find.byKey(ValueKey('action-$category-$label'))).dy,
      ];
      expect(
        topOffsets.take(4).toSet(),
        hasLength(1),
        reason: '$category: $labels at $topOffsets',
      );
      expect(topOffsets[4], greaterThan(topOffsets[0]));
    }

    expectFourColumns('急救措施', ['心外按壓', '同步電擊', '去顫電擊', 'Endo', 'IV Fluid']);
    expectFourColumns('藥物', [
      'Epinephrine',
      '7% Sod. Bicarbonate',
      'Atropine',
      'Adenosine',
      'Amiodarone',
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('only treatment and medication bands scroll independently', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester);
    await addTestPatient(tester, '測試病人');

    const scrollIds = ['treatment-actions', 'medication-actions'];
    for (final scrollId in scrollIds) {
      expect(find.byKey(PageStorageKey<String>(scrollId)), findsOneWidget);
    }

    for (final fixedBandId in [
      'fixed-resuscitation-controls',
      'fixed-resuscitation-outcome',
    ]) {
      final fixedScrollables = find.descendant(
        of: find.byKey(ValueKey<String>(fixedBandId)),
        matching: find.byType(Scrollable),
      );
      expect(fixedScrollables, findsNothing);
    }

    expect(find.text('急救開始情形'), findsOneWidget);
    expect(find.text('新增血壓 / 心跳'), findsWidgets);
    expect(find.text('急救結束情形'), findsOneWidget);
    expect(find.text('呼叫醫師'), findsOneWidget);
    expect(find.text('急救計時'), findsNothing);
    expect(find.text('急救中 · 病人 02'), findsNothing);
    expect(find.text('持續急救'), findsNothing);
    expect(find.text('恢復循環'), findsOneWidget);
    expect(find.text('死亡'), findsOneWidget);

    final treatmentScroll = find.descendant(
      of: find.byKey(const PageStorageKey<String>('treatment-actions')),
      matching: find.byType(Scrollable),
    );
    await tester.drag(treatmentScroll, const Offset(0, -120));
    await tester.pumpAndSettle();

    final treatmentPosition = tester
        .state<ScrollableState>(treatmentScroll)
        .position;
    final medicationScroll = find.descendant(
      of: find.byKey(const PageStorageKey<String>('medication-actions')),
      matching: find.byType(Scrollable),
    );
    final medicationPosition = tester
        .state<ScrollableState>(medicationScroll)
        .position;

    expect(treatmentPosition.pixels, greaterThan(0));
    expect(medicationPosition.pixels, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sidebar settings button opens the settings page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester);
    await addTestPatient(tester, '測試病人');

    await openSettings(tester);
    await tester.pumpAndSettle();

    expect(find.text('設定處置與藥物'), findsOneWidget);
    expect(find.text('新增處置項目'), findsOneWidget);
    expect(find.text('新增藥物項目'), findsOneWidget);
    expect(find.text('新增急救結果項目'), findsOneWidget);
    expect(find.text('返回首頁'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('病人清單'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('new settings items preview and update the emergency panel', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester);
    await addTestPatient(tester, '測試病人');

    await openSettings(tester);
    await addCustomTreatment(tester, name: '測試處置', template: '測試處置紀錄');

    expect(find.text('測試處置'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, '確定更新'));
    await tester.pumpAndSettle();

    expect(find.text('測試處置'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings splits treatment and medication previews evenly', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester);
    await addTestPatient(tester, '版面測試病人');
    await openSettings(tester);

    final treatmentHeight = tester
        .getSize(find.byKey(const ValueKey('settings-preview-treatment')))
        .height;
    final medicationHeight = tester
        .getSize(find.byKey(const ValueKey('settings-preview-medication')))
        .height;

    expect((treatmentHeight - medicationHeight).abs(), lessThan(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('custom treatment inserts prompts, records values and persists', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final requests = await pumpApp(tester);
    await addTestPatient(tester, '自訂處置測試病人');
    await openSettings(tester);
    await tester.tap(find.text('新增處置項目'));
    await tester.pumpAndSettle();

    final saveButton = tester.widget<FilledButton>(
      find.byKey(const ValueKey('treatment-save')),
    );
    expect(saveButton.onPressed, isNull);

    await tester.enterText(
      find.byKey(const ValueKey('treatment-name')),
      '甦醒球給氧',
    );
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('treatment-save')))
          .onPressed,
      isNull,
    );
    const rawTemplate = '使用甦醒球給氧，每分鐘約次，氧氣流量L/min';
    await tester.enterText(
      find.byKey(const ValueKey('treatment-template')),
      rawTemplate,
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('treatment-template')))
          .decoration!
          .hintText,
      isNull,
    );
    final templateField = tester.widget<TextField>(
      find.byKey(const ValueKey('treatment-template')),
    );
    templateField.controller!.value = TextEditingValue(
      text: rawTemplate,
      selection: TextSelection.collapsed(offset: rawTemplate.indexOf('次')),
    );
    await tester.tap(find.byKey(const ValueKey('treatment-insert-prompt')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('treatment-prompt-text')),
      '頻率',
    );
    await tester.tap(find.byKey(const ValueKey('treatment-prompt-insert')));
    await tester.pumpAndSettle();

    final insertedFrequency = '使用甦醒球給氧，每分鐘約{頻率}次，氧氣流量L/min';
    templateField.controller!.value = TextEditingValue(
      text: insertedFrequency,
      selection: TextSelection.collapsed(
        offset: insertedFrequency.indexOf('L/min'),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('treatment-insert-prompt')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('treatment-prompt-text')),
      '流量',
    );
    await tester.tap(find.byKey(const ValueKey('treatment-prompt-insert')));
    await tester.pumpAndSettle();

    final completedTemplate = '使用甦醒球給氧，每分鐘約{頻率}次，氧氣流量{流量}L/min';
    expect(templateField.controller!.text, completedTemplate);
    await tester.enterText(
      find.byKey(const ValueKey('treatment-priority')),
      '10',
    );
    await tester.tap(
      find.byKey(const ValueKey('treatment-selected-color-背景顏色')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('treatment-color-ffffcdd2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('treatment-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('新增藥物項目'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('medication-action-name')),
      '自訂藥物',
    );
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey('medication-action-unit')),
          )
          .controller!
          .text,
      'amp',
    );
    expect(
      tester
          .widget<CheckboxListTile>(
            find.byKey(const ValueKey('medication-action-countdown-enabled')),
          )
          .value,
      isTrue,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('medication-action-countdown-time')),
        matching: find.text('00:03:00'),
      ),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey('medication-action-countdown-time')),
    );
    await tester.pumpAndSettle();
    expect(find.text('設定計時器時間'), findsOneWidget);
    final durationPicker = tester.widget<CupertinoTimerPicker>(
      find.byKey(const ValueKey('medication-countdown-duration-picker')),
    );
    durationPicker.onTimerDurationChanged(const Duration(minutes: 4));
    await tester.tap(
      find.byKey(const ValueKey('medication-countdown-confirm')),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('medication-action-countdown-time')),
        matching: find.text('00:04:00'),
      ),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('medication-action-unit')),
      'mL',
    );
    await tester.tap(
      find.byKey(const ValueKey('medication-selected-color-背景顏色')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('medication-color-ffffe0b2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('medication-action-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, '確定更新'));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    final savedActions = jsonDecode(
      preferences.getString('treatment_actions_v1')!,
    ) as List<dynamic>;
    final savedAction = savedActions.cast<Map<String, dynamic>>().singleWhere(
      (action) => action['name'] == '甦醒球給氧',
    );
    expect(savedAction['recordTemplate'], completedTemplate);
    expect(savedAction['priority'], 10);
    expect(savedAction.containsKey('requiresTime'), isFalse);
    expect(savedAction['textColor'], 0xFF263238);
    expect(savedAction['backgroundColor'], 0xFFFFCDD2);
    final savedMedications = jsonDecode(
      preferences.getString('medication_actions_v1')!,
    ) as List<dynamic>;
    final savedMedication = savedMedications
        .cast<Map<String, dynamic>>()
        .singleWhere((action) => action['name'] == '自訂藥物');
    expect(savedMedication['unit'], 'mL');
    expect(savedMedication['countdownEnabled'], isTrue);
    expect(savedMedication['countdownSeconds'], 240);
    expect(savedMedication['backgroundColor'], 0xFFFFE0B2);

    await startEmergency(tester);
    final actionButton = find.byKey(const ValueKey('action-急救措施-甦醒球給氧'));
    await tester.ensureVisible(actionButton);
    expect(
      tester.getTopLeft(actionButton).dx,
      lessThan(
        tester.getTopLeft(find.byKey(const ValueKey('action-急救措施-心外按壓'))).dx,
      ),
    );
    final actionCard = find
        .descendant(of: actionButton, matching: find.byType(Material))
        .first;
    expect(tester.widget<Material>(actionCard).color, const Color(0xFFFFCDD2));
    final medicationButton = find.byKey(const ValueKey('action-藥物-自訂藥物'));
    await tester.ensureVisible(medicationButton);
    final medicationCard = find
        .descendant(of: medicationButton, matching: find.byType(Material))
        .first;
    expect(
      tester.widget<Material>(medicationCard).color,
      const Color(0xFFFFE0B2),
    );
    await tester.ensureVisible(actionButton);
    await tester.tap(actionButton);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('template-value-0')))
          .decoration!
          .hintText,
      isNull,
    );
    await tester.enterText(
      find.byKey(const ValueKey('template-value-0')),
      '12',
    );
    await tester.enterText(find.byKey(const ValueKey('template-value-1')), '5');
    await tester.tap(find.byKey(const ValueKey('template-value-confirm')));
    await tester.pumpAndSettle();

    final intervention = requests.singleWhere(
      (request) =>
          request.method == 'POST' && request.url.path.endsWith('/log-i'),
    );
    final interventionBody =
        jsonDecode(intervention.body) as Map<String, dynamic>;
    expect(
      interventionBody['logTemplate'],
      '急救措施: 甦醒球給氧（使用甦醒球給氧，每分鐘約12次，氧氣流量5L/min）',
    );
    expect(interventionBody['timestamp'], isNotNull);

    await tester.ensureVisible(medicationButton);
    await tester.tap(medicationButton);
    await tester.pumpAndSettle();
    expect(find.text('mL'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('medication-confirm')));
    await tester.pumpAndSettle();
    final customMedicationRequest = requests.singleWhere(
      (request) =>
          request.method == 'POST' &&
          request.url.path.endsWith('/log-i') &&
          request.body.contains('自訂藥物'),
    );
    final customMedicationBody =
        jsonDecode(customMedicationRequest.body) as Map<String, dynamic>;
    expect(customMedicationBody['logTemplate'], '藥物: 自訂藥物（單位：mL）');
    expect(customMedicationBody['dosage'], 1);
    expect(find.textContaining('自訂藥物 倒數'), findsOneWidget);
    await tester.pump(const Duration(minutes: 4));
    await tester.pumpAndSettle();
    expect(find.text('自訂藥物 給藥提醒'), findsOneWidget);
    expect(find.text('1 mL'), findsOneWidget);
    await tester.tap(
      find.byKey(ValueKey('medication-${'自訂藥物'.hashCode}-reminder-stop')),
    );
    await tester.pumpAndSettle();
    expect(find.text('自訂藥物 給藥提醒'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await pumpApp(tester, clearPreferences: false);
    await tester.pumpAndSettle();
    await addTestPatient(tester, '重啟後測試病人');
    expect(find.byKey(const ValueKey('action-急救措施-甦醒球給氧')), findsOneWidget);
    expect(find.byKey(const ValueKey('action-藥物-自訂藥物')), findsOneWidget);
    await openSettings(tester);
    final deleteTreatmentButton = find.byKey(
      const ValueKey('delete-treatment-甦醒球給氧'),
    );
    await tester.ensureVisible(deleteTreatmentButton);
    await tester.tap(deleteTreatmentButton);
    await tester.pumpAndSettle();
    expect(find.text('刪除自訂處置'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, '取消'));
    await tester.pumpAndSettle();
    expect(deleteTreatmentButton, findsOneWidget);
    await tester.tap(deleteTreatmentButton);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '確定刪除'));
    await tester.pumpAndSettle();

    final deleteMedicationButton = find.byKey(
      const ValueKey('delete-medication-自訂藥物'),
    );
    await tester.ensureVisible(deleteMedicationButton);
    await tester.tap(deleteMedicationButton);
    await tester.pumpAndSettle();
    expect(find.text('刪除自訂藥物'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, '取消'));
    await tester.pumpAndSettle();
    expect(deleteMedicationButton, findsOneWidget);
    await tester.tap(deleteMedicationButton);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '確定刪除'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextButton, '確定更新'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('action-急救措施-甦醒球給氧')), findsNothing);
    expect(find.byKey(const ValueKey('action-藥物-自訂藥物')), findsNothing);
    final remainingTreatments = jsonDecode(
      preferences.getString('treatment_actions_v1')!,
    ) as List<dynamic>;
    expect(
      remainingTreatments.cast<Map<String, dynamic>>().any(
        (action) => action['name'] == '甦醒球給氧',
      ),
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('returning home can discard unconfirmed settings changes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester);
    await addTestPatient(tester, '測試病人');
    await tester.tap(find.byTooltip('設定'));
    await tester.pumpAndSettle();
    ScaffoldMessenger.of(
      tester.element(find.byKey(const ValueKey('settings-return-home'))),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    await addCustomTreatment(tester, name: '未更新處置', template: '未更新處置紀錄');

    await tester.tap(find.byKey(const ValueKey('settings-return-home')));
    await tester.pumpAndSettle();

    expect(find.text('變更項目未更新'), findsOneWidget);
    expect(find.textContaining('請按「確定更新」'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, '是'));
    await tester.pumpAndSettle();

    expect(find.text('病人清單'), findsOneWidget);
    expect(find.text('未更新處置'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('declining to discard keeps settings open for confirmation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester);
    await addTestPatient(tester, '測試病人');
    await tester.tap(find.byTooltip('設定'));
    await tester.pumpAndSettle();
    ScaffoldMessenger.of(
      tester.element(find.byKey(const ValueKey('settings-return-home'))),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    await addCustomTreatment(tester, name: '保留處置', template: '保留處置紀錄');

    await tester.tap(find.byKey(const ValueKey('settings-return-home')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, '否'));
    await tester.pumpAndSettle();

    expect(find.text('設定處置與藥物'), findsOneWidget);
    expect(find.text('保留處置'), findsOneWidget);
    expect(find.text('確定更新'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, '確定更新'));
    await tester.pumpAndSettle();

    expect(find.text('病人清單'), findsOneWidget);
    expect(find.text('保留處置'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dragging a preview item changes its order on the main page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester);
    await addTestPatient(tester, '測試病人');
    await openSettings(tester);

    final firstItem = find.text('心外按壓');
    final secondItem = find.text('同步電擊');
    final gesture = await tester.startGesture(tester.getCenter(firstItem));
    await gesture.moveTo(tester.getCenter(secondItem));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(secondItem).dx,
      lessThan(tester.getTopLeft(firstItem).dx),
    );

    await tester.tap(find.widgetWithText(TextButton, '確定更新'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('同步電擊').first).dx,
      lessThan(tester.getTopLeft(find.text('心外按壓').first).dx),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('medication and outcome order updates after confirmation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester);
    await addTestPatient(tester, '測試病人');
    await tester.tap(find.byTooltip('設定'));
    await tester.pumpAndSettle();

    Future<void> dragItem(String from, String to) async {
      final gesture = await tester.startGesture(
        tester.getCenter(find.text(from)),
      );
      await gesture.moveTo(tester.getCenter(find.text(to)));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
    }

    await dragItem('Epinephrine', '7% Sod. Bicarbonate');
    await dragItem('恢復循環', '死亡');

    await tester.tap(find.widgetWithText(TextButton, '確定更新'));
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.text('7% Sod. Bicarbonate').first).dx,
      lessThan(tester.getTopLeft(find.text('Epinephrine').first).dx),
    );
    expect(
      tester.getTopLeft(find.text('死亡').first).dx,
      lessThan(tester.getTopLeft(find.text('恢復循環').first).dx),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('deleting one and all records syncs with the backend', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final requests = await pumpApp(tester);
    await addTestPatient(tester, '急救紀錄刪除測試病人');
    await startEmergency(tester);

    final medicationButton = find.byKey(
      const ValueKey('action-藥物-Epinephrine'),
    );
    await tester.ensureVisible(medicationButton);
    await tester.tap(medicationButton);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('medication-confirm')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('history-drawer-toggle')));
    await tester.pumpAndSettle();
    final intervention = find.byKey(const ValueKey('emergency-record-1'));
    await tester.drag(intervention, const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('確定刪除紀錄？'), findsOneWidget);
    await tester.tap(find.text('確定刪除'));
    await tester.pumpAndSettle();
    expect(
      requests.any(
        (request) =>
            request.method == 'DELETE' &&
            request.url.path == '/api/emergency-logs/1/log-i/1',
      ),
      isTrue,
    );

    await tester.tap(
      find.byKey(const ValueKey('delete-all-emergency-records')),
    );
    await tester.pumpAndSettle();
    expect(find.text('確定刪除全部急救紀錄？'), findsOneWidget);
    await tester.tap(find.text('確定刪除'));
    await tester.pumpAndSettle();
    expect(
      requests.any(
        (request) =>
            request.method == 'DELETE' &&
            request.url.path == '/api/emergency-logs/1',
      ),
      isTrue,
    );
    expect(find.text('尚無急救紀錄'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'patient can choose a past emergency episode by number and time',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final requests = await pumpApp(tester);
      await addTestPatient(tester, '多次急救測試病人');
      await startEmergency(tester);

      final medicationButton = find.byKey(
        const ValueKey('action-藥物-Epinephrine'),
      );
      await tester.ensureVisible(medicationButton);
      await tester.tap(medicationButton);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('medication-confirm')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('恢復循環'));
      await tester.tap(find.text('恢復循環'));
      await tester.pumpAndSettle();
      expect(
        requests.any(
          (request) =>
              request.method == 'PUT' &&
              request.url.path == '/api/emergency-logs/1/end',
        ),
        isTrue,
      );

      await startEmergency(tester);
      await tester.tap(find.byKey(const ValueKey('history-drawer-toggle')));
      await tester.pumpAndSettle();
      final panel = find.byType(EmergencyHistoryPanel);
      final dropdown = find.byKey(const ValueKey('emergency-episode-dropdown'));
      expect(tester.widget<DropdownButton<int>>(dropdown).value, 2);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      final firstEpisode = find.textContaining('第 1 次 ·');
      expect(firstEpisode, findsOneWidget);
      await tester.tap(firstEpisode);
      await tester.pumpAndSettle();
      expect(tester.widget<DropdownButton<int>>(dropdown).value, 1);
      expect(
        find.descendant(of: panel, matching: find.text('Epinephrine')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
