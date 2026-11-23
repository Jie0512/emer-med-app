import 'package:flutter/material.dart';

import '../../models/emergency_action_config.dart';
import '../../models/emergency_patient.dart';
import '../../screens/settings/settings_screen.dart';
import '../../widgets/emergency/emergency_action_panel.dart';
import '../../widgets/emergency/emergency_history_panel.dart';
import '../../widgets/emergency/patient_time_panel.dart';

class EmergencyDashboardScreen extends StatefulWidget {
  const EmergencyDashboardScreen({super.key});

  @override
  State<EmergencyDashboardScreen> createState() =>
      _EmergencyDashboardScreenState();
}

class _EmergencyDashboardScreenState extends State<EmergencyDashboardScreen> {
  static const _dividerColor = Color(0xFFE2E7E9);
  var _actionConfig = const EmergencyActionConfig();
  final List<EmergencyPatient> _patients = [
    const EmergencyPatient(id: 'patient-1', name: '病人 01'),
    const EmergencyPatient(id: 'patient-2', name: '病人 02'),
    const EmergencyPatient(id: 'patient-3', name: '病人 03'),
  ];
  late String _selectedPatientId = _patients[1].id;
  final Map<String, List<EmergencyRecord>> _records = {
    'patient-2': [
      EmergencyRecord(
        timestamp: DateTime.now().subtract(const Duration(seconds: 28)),
        title: '急救開始',
        category: '系統紀錄',
      ),
      EmergencyRecord(
        timestamp: DateTime.now().subtract(const Duration(seconds: 44)),
        title: 'Epinephrine',
        category: '藥物',
      ),
      EmergencyRecord(
        timestamp: DateTime.now().subtract(const Duration(seconds: 58)),
        title: '心外按壓',
        category: '急救措施',
      ),
      EmergencyRecord(
        timestamp: DateTime.now().subtract(
          const Duration(minutes: 1, seconds: 24),
        ),
        title: '同步電擊',
        category: '急救措施',
      ),
      EmergencyRecord(
        timestamp: DateTime.now().subtract(
          const Duration(minutes: 1, seconds: 49),
        ),
        title: '新增血壓 / 心跳',
        category: '生命徵象',
      ),
    ],
  };

  EmergencyPatient get _selectedPatient =>
      _patients.firstWhere((patient) => patient.id == _selectedPatientId);

  void _selectPatient(String patientId) {
    setState(() => _selectedPatientId = patientId);
  }

  Future<void> _addPatient() async {
    var enteredName = '';
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('新增病人'),
        content: TextField(
          autofocus: true,
          decoration: const InputDecoration(labelText: '病人姓名或識別名稱'),
          onChanged: (value) => enteredName = value,
          onSubmitted: (value) => Navigator.of(context).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(enteredName),
            child: const Text('新增'),
          ),
        ],
      ),
    );

    final trimmedName = name?.trim();
    if (trimmedName == null || trimmedName.isEmpty || !mounted) return;

    final patient = EmergencyPatient(
      id: 'patient-${DateTime.now().microsecondsSinceEpoch}',
      name: trimmedName,
    );
    setState(() {
      _patients.add(patient);
      _selectedPatientId = patient.id;
    });
  }

  void _addRecord(String title, String category) {
    setState(() {
      _records
          .putIfAbsent(_selectedPatientId, () => [])
          .insert(
            0,
            EmergencyRecord(
              timestamp: DateTime.now(),
              title: title,
              category: category,
            ),
          );
    });
  }

  Future<void> _openSettings() async {
    final updatedConfig = await Navigator.of(context)
        .push<EmergencyActionConfig>(
          MaterialPageRoute<EmergencyActionConfig>(
            builder: (_) => SettingsScreen(initialConfig: _actionConfig),
          ),
        );

    if (updatedConfig != null && mounted) {
      setState(() => _actionConfig = updatedConfig);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedRecords = _records[_selectedPatientId] ?? const [];
    final latestRecordTitle = selectedRecords.isEmpty
        ? '尚無紀錄'
        : selectedRecords.first.title;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 1100) {
              return Row(
                children: [
                  SizedBox(
                    width: 238,
                    child: PatientTimePanel(
                      patients: _patients,
                      selectedPatientId: _selectedPatientId,
                      onPatientSelected: _selectPatient,
                      onAddPatient: _addPatient,
                      onSettingsPressed: _openSettings,
                    ),
                  ),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: _dividerColor,
                  ),
                  Expanded(
                    child: EmergencyActionPanel(
                      config: _actionConfig,
                      patientId: _selectedPatient.id,
                      patientName: _selectedPatient.name,
                      recordCount: selectedRecords.length,
                      latestRecordTitle: latestRecordTitle,
                      onRecordAction: _addRecord,
                    ),
                  ),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: _dividerColor,
                  ),
                  SizedBox(
                    width: 292,
                    child: EmergencyHistoryPanel(
                      patientName: _selectedPatient.name,
                      records: _records[_selectedPatientId] ?? const [],
                    ),
                  ),
                ],
              );
            }

            if (constraints.maxWidth >= 760) {
              return Column(
                children: [
                  SizedBox(
                    height: 104,
                    child: PatientTimePanel(
                      compact: true,
                      patients: _patients,
                      selectedPatientId: _selectedPatientId,
                      onPatientSelected: _selectPatient,
                      onAddPatient: _addPatient,
                      onSettingsPressed: _openSettings,
                    ),
                  ),
                  const Divider(height: 1, color: _dividerColor),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: EmergencyActionPanel(
                            config: _actionConfig,
                            patientId: _selectedPatient.id,
                            patientName: _selectedPatient.name,
                            recordCount: selectedRecords.length,
                            latestRecordTitle: latestRecordTitle,
                            onRecordAction: _addRecord,
                          ),
                        ),
                        const VerticalDivider(
                          width: 1,
                          thickness: 1,
                          color: _dividerColor,
                        ),
                        SizedBox(
                          width: 246,
                          child: EmergencyHistoryPanel(
                            patientName: _selectedPatient.name,
                            records: _records[_selectedPatientId] ?? const [],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }

            return Column(
              children: [
                SizedBox(
                  height: 98,
                  child: PatientTimePanel(
                    compact: true,
                    patients: _patients,
                    selectedPatientId: _selectedPatientId,
                    onPatientSelected: _selectPatient,
                    onAddPatient: _addPatient,
                    onSettingsPressed: _openSettings,
                  ),
                ),
                const Divider(height: 1, color: _dividerColor),
                Expanded(
                  child: EmergencyActionPanel(
                    config: _actionConfig,
                    patientId: _selectedPatient.id,
                    patientName: _selectedPatient.name,
                    recordCount: selectedRecords.length,
                    latestRecordTitle: latestRecordTitle,
                    onRecordAction: _addRecord,
                  ),
                ),
                const Divider(height: 1, color: _dividerColor),
                SizedBox(
                  height: 182,
                  child: EmergencyHistoryPanel(
                    compact: true,
                    patientName: _selectedPatient.name,
                    records: _records[_selectedPatientId] ?? const [],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
