import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/emergency_action_config.dart';
import '../../models/emergency_patient.dart';
import '../../services/api_service.dart';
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
  static const _historyDrawerHandleWidth = 36.0;
  final ApiService _apiService = ApiService();
  var _actionConfig = const EmergencyActionConfig();
  var _isHistoryDrawerOpen = false;
  final List<EmergencyPatient> _patients = [];
  var _selectedPatientId = '';
  final Map<String, List<EmergencyRecord>> _records = {};
  final Map<String, int> _emergencyLogIds = {};
  final Set<String> _startingPatients = {};

  @override
  void initState() {
    super.initState();
    unawaited(_loadPatients());
  }

  @override
  void dispose() {
    _apiService.close();
    super.dispose();
  }

  EmergencyPatient get _selectedPatient =>
      _patients.firstWhere((patient) => patient.id == _selectedPatientId);

  void _selectPatient(String patientId) {
    setState(() => _selectedPatientId = patientId);
    final emergencyLogId = _emergencyLogIds[patientId];
    if (emergencyLogId != null) {
      unawaited(
        _refreshCompleteRecord(patientId, emergencyLogId).catchError((error) {
          _showApiError(error);
        }),
      );
    }
  }

  Future<void> _loadPatients() async {
    try {
      final patients = await _apiService.findPatients();
      if (!mounted || patients.isEmpty) return;
      setState(() {
        _patients
          ..clear()
          ..addAll(patients);
        _selectedPatientId = patients.first.id;
      });
    } catch (error) {
      _showApiError(error);
    }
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

    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final barcode = 'APP-$timestamp';
    EmergencyPatient patient;
    try {
      patient = await _apiService.createPatient(
        EmergencyPatient(id: '', name: trimmedName, barcode: barcode),
      );
    } catch (error) {
      patient = EmergencyPatient(
        id: 'local-$timestamp',
        name: trimmedName,
        barcode: barcode,
      );
      _showApiError(error);
    }
    if (!mounted) return;
    setState(() {
      _patients.add(patient);
      _selectedPatientId = patient.id;
    });
  }

  void _addRecord(String title, String category) {
    final timestamp = DateTime.now();
    final patient = _selectedPatient;
    setState(() {
      _records
          .putIfAbsent(_selectedPatientId, () => [])
          .insert(
            0,
            EmergencyRecord(
              timestamp: timestamp,
              title: title,
              category: category,
            ),
          );
    });
    unawaited(_syncRecord(patient, title, category, timestamp));
  }

  Future<void> _syncRecord(
    EmergencyPatient patient,
    String title,
    String category,
    DateTime timestamp,
  ) async {
    try {
      if (title == '急救開始情形') {
        if (patient.serverId == null ||
            _emergencyLogIds.containsKey(patient.id) ||
            !_startingPatients.add(patient.id)) {
          return;
        }
        try {
          final emergencyLogId = await _apiService.createEmergencyLog(
            patientId: patient.serverId!,
            startTime: timestamp,
          );
          _emergencyLogIds[patient.id] = emergencyLogId;
          await _refreshCompleteRecord(patient.id, emergencyLogId);
        } finally {
          _startingPatients.remove(patient.id);
        }
        return;
      }

      final emergencyLogId = _emergencyLogIds[patient.id];
      if (emergencyLogId == null) return;

      if (title == '新增血壓 / 心跳') {
        final assessment = await _showAssessmentDialog(initial: true);
        if (assessment == null) return;
        await _apiService.saveInitialAssessment(emergencyLogId, assessment);
        await _apiService.addIntervention(emergencyLogId, {
          'timestamp': timestamp.toIso8601String(),
          'logTemplate': '生命徵象: $title',
        });
      } else if (title == '急救結束情形') {
        final assessment = await _showAssessmentDialog(initial: false);
        if (assessment == null) return;
        await _apiService.endEmergency(
          emergencyLogId,
          endTime: timestamp,
          outcome: assessment['destination'] as String? ?? '急救結束',
        );
        await _apiService.saveOutcomeAssessment(emergencyLogId, assessment);
      } else if (category == '急救結果') {
        await _apiService.endEmergency(
          emergencyLogId,
          endTime: timestamp,
          outcome: title,
        );
        await _apiService.saveOutcomeAssessment(emergencyLogId, {
          'destination': title,
        });
      } else {
        final medication = category == '藥物'
            ? await _showMedicationDialog()
            : null;
        if (category == '藥物' && medication == null) return;
        await _apiService.addIntervention(emergencyLogId, {
          'timestamp': timestamp.toIso8601String(),
          'logTemplate': '$category: $title',
          ...?medication,
        });
      }
      await _refreshCompleteRecord(patient.id, emergencyLogId);
    } catch (error) {
      _showApiError(error);
    }
  }

  Future<Map<String, dynamic>?> _showMedicationDialog() async {
    final controllers = {
      'dosage': TextEditingController(),
      'levophed': TextEditingController(),
      'dopamin': TextEditingController(),
      'fentanyl': TextEditingController(),
      'dormicum': TextEditingController(),
    };
    try {
      return await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('輸入給藥劑量與速率'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final entry in controllers.entries)
                  TextField(
                    controller: entry.value,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(labelText: entry.key),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, {
                for (final entry in controllers.entries)
                  entry.key: double.tryParse(entry.value.text.trim()),
              }),
              child: const Text('儲存'),
            ),
          ],
        ),
      );
    } finally {
      for (final controller in controllers.values) {
        controller.dispose();
      }
    }
  }

  Future<Map<String, dynamic>?> _showAssessmentDialog({
    required bool initial,
  }) async {
    final fields = initial
        ? <String, String>{
            'hasPulse': '脈搏（0/1）',
            'breathe': '呼吸',
            'spo2': '血氧 SPO2',
            'heartRate': '心率',
            'heartbeat': '心跳',
            'bloodPressure': '血壓',
            'gcs': 'GCS',
            'pupilSize': '瞳孔大小',
          }
        : <String, String>{
            'hasPulse': '脈搏（0/1）',
            'breathe': '呼吸',
            'spo2': '血氧 SPO2',
            'heartRate': '心率',
            'heartbeat': '心跳',
            'bloodPressure': '血壓',
            'destination': '結案去向',
          };
    final controllers = {
      for (final entry in fields.entries) entry.key: TextEditingController(),
    };
    try {
      return await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(initial ? '初始評估' : '結案評估'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final entry in fields.entries)
                  TextField(
                    controller: controllers[entry.key],
                    keyboardType: entry.key == 'hasPulse'
                        ? TextInputType.number
                        : TextInputType.text,
                    decoration: InputDecoration(labelText: entry.value),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, {
                for (final entry in controllers.entries)
                  entry.key: entry.key == 'hasPulse'
                      ? int.tryParse(entry.value.text.trim())
                      : entry.value.text.trim().isEmpty
                      ? null
                      : entry.value.text.trim(),
              }),
              child: const Text('儲存'),
            ),
          ],
        ),
      );
    } finally {
      for (final controller in controllers.values) {
        controller.dispose();
      }
    }
  }

  Future<void> _refreshCompleteRecord(
    String patientId,
    int emergencyLogId,
  ) async {
    final complete = await _apiService.findCompleteRecord(emergencyLogId);
    final entries = await _apiService.findInterventions(emergencyLogId);
    final remoteRecords = <EmergencyRecord>[];
    final emergencyLog = complete['emergencyLog'];
    if (emergencyLog is Map) {
      final log = Map<String, dynamic>.from(emergencyLog);
      final startTime = DateTime.tryParse(log['startTime']?.toString() ?? '');
      if (startTime != null) {
        remoteRecords.add(
          EmergencyRecord(
            timestamp: startTime,
            title: '急救開始情形',
            category: '系統紀錄',
          ),
        );
      }
      final endTime = DateTime.tryParse(log['endTime']?.toString() ?? '');
      if (endTime != null) {
        remoteRecords.add(
          EmergencyRecord(
            timestamp: endTime,
            title: '急救結束情形',
            category: '系統紀錄',
          ),
        );
      }
      final outcome = log['outcome']?.toString();
      if (outcome != null && outcome.isNotEmpty && endTime != null) {
        remoteRecords.add(
          EmergencyRecord(timestamp: endTime, title: outcome, category: '急救結果'),
        );
      }
    }
    for (final entry in entries) {
      final template = entry['logTemplate']?.toString() ?? '';
      remoteRecords.add(
        EmergencyRecord(
          timestamp:
              DateTime.tryParse(entry['timestamp']?.toString() ?? '') ??
              DateTime.now(),
          title: template.contains(': ')
              ? template.substring(template.indexOf(': ') + 2)
              : template.isEmpty
              ? '急救紀錄'
              : template,
          category: _categoryForTemplate(template),
          serverId: (entry['id'] as num?)?.toInt(),
        ),
      );
    }
    final localSystemRecords =
        (_records[patientId] ?? const <EmergencyRecord>[]).where((record) {
          if (record.category != '系統紀錄' && record.category != '急救結果') {
            return false;
          }
          return !remoteRecords.any(
            (remote) =>
                remote.title == record.title &&
                remote.category == record.category &&
                remote.timestamp.isAtSameMomentAs(record.timestamp),
          );
        });
    final merged = [...remoteRecords, ...localSystemRecords]
      ..sort((left, right) => right.timestamp.compareTo(left.timestamp));
    if (mounted) {
      setState(() => _records[patientId] = merged);
    }
  }

  String _categoryForTemplate(String template) {
    if (template.startsWith('藥物:')) return '藥物';
    if (template.startsWith('急救措施:')) return '急救措施';
    if (template.startsWith('生命徵象:')) return '生命徵象';
    if (template.startsWith('通報:')) return '通報';
    return '急救紀錄';
  }

  void _showApiError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('後端請求失敗，已保留本機資料：$error'),
          duration: const Duration(seconds: 5),
        ),
      );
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

  Widget _buildDashboardContent(
    BoxConstraints constraints,
    List<EmergencyRecord> selectedRecords,
    String latestRecordTitle,
  ) {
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
          const VerticalDivider(width: 1, thickness: 1, color: _dividerColor),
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
            child: EmergencyActionPanel(
              config: _actionConfig,
              patientId: _selectedPatient.id,
              patientName: _selectedPatient.name,
              recordCount: selectedRecords.length,
              latestRecordTitle: latestRecordTitle,
              onRecordAction: _addRecord,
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
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_patients.isEmpty) {
      return Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final patientPanel = PatientTimePanel(
                patients: _patients,
                selectedPatientId: _selectedPatientId,
                onPatientSelected: _selectPatient,
                onAddPatient: _addPatient,
                onSettingsPressed: _openSettings,
              );
              final emptyMessage = Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.people_outline,
                        color: Color(0xFF176B72),
                        size: 48,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        '目前沒有病人',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text('請從病人清單新增病人後開始使用'),
                    ],
                  ),
                ),
              );

              if (constraints.maxWidth >= 1100) {
                return Row(
                  children: [
                    SizedBox(width: 238, child: patientPanel),
                    const VerticalDivider(
                      width: 1,
                      thickness: 1,
                      color: _dividerColor,
                    ),
                    Expanded(child: emptyMessage),
                  ],
                );
              }

              return Column(
                children: [
                  SizedBox(
                    height: constraints.maxWidth >= 760 ? 104 : 98,
                    child: PatientTimePanel(
                      patients: _patients,
                      selectedPatientId: _selectedPatientId,
                      onPatientSelected: _selectPatient,
                      onAddPatient: _addPatient,
                      compact: true,
                    ),
                  ),
                  const Divider(height: 1, color: _dividerColor),
                  Expanded(child: emptyMessage),
                ],
              );
            },
          ),
        ),
      );
    }

    final selectedRecords = _records[_selectedPatientId] ?? const [];
    final latestRecordTitle = selectedRecords.isEmpty
        ? '尚無紀錄'
        : selectedRecords.first.title;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final drawerWidth = math.min(328.0, constraints.maxWidth);
            return Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned.fill(
                  child: _buildDashboardContent(
                    constraints,
                    selectedRecords,
                    latestRecordTitle,
                  ),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeInOut,
                  top: 0,
                  bottom: 0,
                  right: _isHistoryDrawerOpen
                      ? 0
                      : -drawerWidth + _historyDrawerHandleWidth,
                  width: drawerWidth,
                  child: Row(
                    children: [
                      SizedBox(
                        width: _historyDrawerHandleWidth,
                        child: Center(
                          child: Material(
                            color: _isHistoryDrawerOpen
                                ? Colors.white
                                : const Color(0xFF176B72),
                            elevation: 4,
                            shape: RoundedRectangleBorder(
                              borderRadius: const BorderRadius.horizontal(
                                left: Radius.circular(12),
                              ),
                              side: BorderSide(
                                color: _isHistoryDrawerOpen
                                    ? _dividerColor
                                    : const Color(0xFF176B72),
                              ),
                            ),
                            child: IconButton(
                              key: const ValueKey('history-drawer-toggle'),
                              tooltip: _isHistoryDrawerOpen
                                  ? '收合急救紀錄'
                                  : '展開急救紀錄',
                              onPressed: () => setState(
                                () => _isHistoryDrawerOpen =
                                    !_isHistoryDrawerOpen,
                              ),
                              color: _isHistoryDrawerOpen
                                  ? const Color(0xFF176B72)
                                  : Colors.white,
                              icon: Icon(
                                _isHistoryDrawerOpen
                                    ? Icons.chevron_right
                                    : Icons.chevron_left,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: IgnorePointer(
                          ignoring: !_isHistoryDrawerOpen,
                          child: ExcludeSemantics(
                            excluding: !_isHistoryDrawerOpen,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: const Border(
                                  left: BorderSide(color: _dividerColor),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.12),
                                    blurRadius: 16,
                                    offset: const Offset(-4, 0),
                                  ),
                                ],
                              ),
                              child: EmergencyHistoryPanel(
                                patientName: _selectedPatient.name,
                                records:
                                    _records[_selectedPatientId] ?? const [],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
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
