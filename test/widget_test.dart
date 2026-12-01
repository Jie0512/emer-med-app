import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emer_med_app/main.dart';
import 'package:emer_med_app/models/emergency_patient.dart';
import 'package:emer_med_app/widgets/emergency/patient_time_panel.dart';

Future<void> addTestPatient(WidgetTester tester, String name) async {
  final addPatientTooltip = find.byTooltip('新增病人');
  await tester.tap(
    addPatientTooltip.evaluate().isNotEmpty
        ? addPatientTooltip
        : find.text('新增病人'),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), name);
  await tester.tap(find.widgetWithText(FilledButton, '新增'));
  await tester.pumpAndSettle();
  tester
      .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
      .hideCurrentSnackBar();
  await tester.pumpAndSettle();
}

Future<void> openSettings(WidgetTester tester) async {
  final settingsButton = find.byIcon(Icons.settings_outlined);
  await tester.ensureVisible(settingsButton);
  await tester.tap(settingsButton);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('patient panel clock updates every second and disposes timer', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 100,
            child: PatientTimePanel(
              compact: true,
              patients: const [
                EmergencyPatient(id: 'patient-1', name: '病人 01'),
              ],
              selectedPatientId: 'patient-1',
              onPatientSelected: (_) {},
              onAddPatient: () {},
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

    await tester.pumpWidget(const EmerMedApp());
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

    await tester.tap(find.text('急救開始情形'));
    await tester.pump();
    await waitForTimerTick();
    final patientBTime = tester.widget<Text>(timer).data;
    expect(patientBTime, isNot('00:00:00'));

    await tester.tap(find.text('測試病人甲').first);
    await tester.pump();
    expect(tester.widget<Text>(timer).data, '00:00:00');
    await waitForTimerTick();
    expect(tester.widget<Text>(timer).data, '00:00:00');

    await tester.tap(find.text('急救開始情形'));
    await tester.pump();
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

  testWidgets('dashboard starts without demo patients and offers add patient', (
    tester,
  ) async {
    await tester.pumpWidget(const EmerMedApp());

    expect(find.text('目前沒有病人'), findsOneWidget);
    expect(find.byTooltip('新增病人'), findsOneWidget);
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

    await tester.pumpWidget(const EmerMedApp());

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

    await tester.pumpWidget(const EmerMedApp());
    await addTestPatient(tester, '新病人');

    expect(find.text('新病人'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('history-drawer-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('新病人 急救紀錄'), findsOneWidget);
    expect(find.text('尚無急救紀錄'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard adapts to a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const EmerMedApp());

    expect(find.text('目前沒有病人'), findsOneWidget);
    expect(find.byTooltip('新增病人'), findsOneWidget);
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

    await tester.pumpWidget(const EmerMedApp());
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

    await tester.pumpWidget(const EmerMedApp());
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

    await tester.pumpWidget(const EmerMedApp());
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

    await tester.pumpWidget(const EmerMedApp());
    await addTestPatient(tester, '測試病人');

    await openSettings(tester);
    await tester.tap(find.text('新增處置項目'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '測試處置');
    await tester.tap(find.widgetWithText(FilledButton, '新增'));
    await tester.pumpAndSettle();

    expect(find.text('測試處置'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, '確定更新'));
    await tester.pumpAndSettle();

    expect(find.text('測試處置'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('returning home can discard unconfirmed settings changes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const EmerMedApp());
    await addTestPatient(tester, '測試病人');
    await tester.tap(find.byTooltip('設定'));
    await tester.pumpAndSettle();
    ScaffoldMessenger.of(
      tester.element(find.byKey(const ValueKey('settings-return-home'))),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.tap(find.text('新增處置項目'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '未更新處置');
    await tester.tap(find.widgetWithText(FilledButton, '新增'));
    await tester.pumpAndSettle();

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

    await tester.pumpWidget(const EmerMedApp());
    await addTestPatient(tester, '測試病人');
    await tester.tap(find.byTooltip('設定'));
    await tester.pumpAndSettle();
    ScaffoldMessenger.of(
      tester.element(find.byKey(const ValueKey('settings-return-home'))),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.tap(find.text('新增處置項目'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '保留處置');
    await tester.tap(find.widgetWithText(FilledButton, '新增'));
    await tester.pumpAndSettle();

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

    await tester.pumpWidget(const EmerMedApp());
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

    await tester.pumpWidget(const EmerMedApp());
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
}
