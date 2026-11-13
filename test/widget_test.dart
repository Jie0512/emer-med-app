import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emer_med_app/main.dart';

void main() {
  testWidgets('dashboard shows patient, treatment, and history sections', (
    tester,
  ) async {
    await tester.pumpWidget(const EmerMedApp());

    expect(find.byIcon(Icons.qr_code_scanner), findsOneWidget);
    expect(find.text('急救措施'), findsWidgets);
    expect(find.text('急救紀錄'), findsWidgets);
    expect(find.text('匯出 Excel'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard adapts to a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const EmerMedApp());

    expect(find.text('病人 02'), findsOneWidget);
    expect(find.text('心外按壓'), findsOneWidget);
    expect(find.text('IOE 文本'), findsOneWidget);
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
    expect(find.text('新增血壓 / 心跳'), findsOneWidget);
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

    await tester.tap(find.byTooltip('設定'));
    await tester.pumpAndSettle();

    expect(find.text('設定處置與藥物'), findsOneWidget);
    expect(find.text('新增處置項目'), findsOneWidget);
    expect(find.text('新增藥物項目'), findsOneWidget);
    expect(find.text('新增急救結果項目'), findsOneWidget);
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

    await tester.tap(find.byTooltip('設定'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('新增處置項目'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '測試處置');
    await tester.tap(find.widgetWithText(FilledButton, '新增'));
    await tester.pumpAndSettle();

    expect(find.text('測試處置'), findsOneWidget);

    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();

    expect(find.text('測試處置'), findsOneWidget);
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
    await tester.tap(find.byTooltip('設定'));
    await tester.pumpAndSettle();

    final firstItem = find.text('心外按壓');
    final secondItem = find.text('同步電擊');
    final gesture = await tester.startGesture(tester.getCenter(firstItem));
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.moveTo(tester.getCenter(secondItem));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(secondItem).dx,
      lessThan(tester.getTopLeft(firstItem).dx),
    );

    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('同步電擊').first).dx,
      lessThan(tester.getTopLeft(find.text('心外按壓').first).dx),
    );
    expect(tester.takeException(), isNull);
  });
}
