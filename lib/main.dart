import 'package:flutter/material.dart';

import 'services/api_service.dart';
import 'screens/emergency_dashboard/emergency_dashboard_screen.dart';
import 'widgets/emergency/barcode_scanner_dialog.dart'
    show BarcodeScannerCallback;

void main() {
  runApp(const EmerMedApp());
}

class EmerMedApp extends StatelessWidget {
  const EmerMedApp({
    super.key,
    this.apiService,
    this.barcodeScanner,
    this.epinephrineReminderSound,
  });

  final ApiService? apiService;
  final BarcodeScannerCallback? barcodeScanner;
  final Future<void> Function()? epinephrineReminderSound;

  @override
  Widget build(BuildContext context) {
    const teal = Color(0xFF176B72);

    return MaterialApp(
      title: '急救紀錄系統',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: teal,
          primary: teal,
          surface: const Color(0xFFF5F7F8),
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F7F8),
        useMaterial3: true,
        fontFamily: 'NotoSansTC',
      ),
      home: EmergencyDashboardScreen(
        apiService: apiService,
        barcodeScanner: barcodeScanner,
        epinephrineReminderSound: epinephrineReminderSound,
      ),
    );
  }
}
