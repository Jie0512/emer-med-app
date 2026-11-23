import 'package:flutter/material.dart';

import 'screens/emergency_dashboard/emergency_dashboard_screen.dart';

void main() {
  runApp(const EmerMedApp());
}

class EmerMedApp extends StatelessWidget {
  const EmerMedApp({super.key});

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
      home: const EmergencyDashboardScreen(),
    );
  }
}
