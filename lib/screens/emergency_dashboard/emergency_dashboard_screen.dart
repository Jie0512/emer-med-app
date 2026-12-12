import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/emergency_action_config.dart';
import '../../models/emergency_nurse.dart';
import '../../models/emergency_patient.dart';
import '../../services/api_service.dart';
import '../../screens/settings/settings_screen.dart';
import '../../widgets/emergency/barcode_scanner_dialog.dart';
import '../../widgets/emergency/emergency_action_panel.dart';
import '../../widgets/emergency/emergency_end_dialog.dart';
import '../../widgets/emergency/doctor_call_dialog.dart';
import '../../widgets/emergency/custom_medication_dialog.dart';
import '../../widgets/emergency/emergency_history_panel.dart';
import '../../widgets/emergency/emergency_start_dialog.dart';
import '../../widgets/emergency/epinephrine_reminder_dialog.dart';
import '../../widgets/emergency/medication_dosage_dialog.dart';
import '../../widgets/emergency/patient_time_panel.dart';
import '../../widgets/emergency/treatment_value_dialog.dart';
import '../../widgets/emergency/vital_signs_dialog.dart';

class EmergencyDashboardScreen extends StatefulWidget {
  const EmergencyDashboardScreen({
    super.key,
    this.apiService,
    this.barcodeScanner,
    this.epinephrineReminderSound,
  });

  final ApiService? apiService;
  final BarcodeScannerCallback? barcodeScanner;
  final Future<void> Function()? epinephrineReminderSound;

  @override
  State<EmergencyDashboardScreen> createState() =>
      _EmergencyDashboardScreenState();
}

class _EmergencyDashboardScreenState extends State<EmergencyDashboardScreen> {
  static const _dividerColor = Color(0xFFE2E7E9);
  static const _historyDrawerHandleWidth = 36.0;
  late final ApiService _apiService;
  var _actionConfig = const EmergencyActionConfig();
  var _isHistoryDrawerOpen = false;
  final List<EmergencyPatient> _patients = [];
  EmergencyNurse? _nurse;
  var _selectedPatientId = '';
  final Map<String, List<EmergencyRecord>> _records = {};
  final Map<String, int> _emergencyLogIds = {};
  final Set<String> _startingPatients = {};
  final Map<String, int> _epinephrineSecondsRemaining = {};
  final Map<String, int> _epinephrineDoseCounts = {};
  final Map<String, double> _epinephrineLastDoses = {};
  final Set<String> _epinephrineReminderStoppedPatients = {};
  final Set<String> _completedEmergencyPatients = {};
  Timer? _epinephrineTicker;
  String? _activeEpinephrineReminderPatientId;

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? ApiService();
    unawaited(_loadPatients());
  }

  @override
  void dispose() {
    _epinephrineTicker?.cancel();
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
    final barcode = await _scanBarcode();
    if (barcode == null || !mounted) return;

    try {
      final existing = await _apiService.findPatientByBarcode(barcode);
      if (!mounted) return;
      if (existing != null) {
        setState(() {
          if (!_patients.any((patient) => patient.id == existing.id)) {
            _patients.add(existing);
          }
          _selectedPatientId = existing.id;
        });
        return;
      }
    } catch (error) {
      _showApiError(error);
      return;
    }

    var enteredName = '';
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('補登病人姓名'),
        content: TextField(
          autofocus: true,
          maxLength: 255,
          decoration: const InputDecoration(labelText: '病人姓名（可稍後補登）'),
          onChanged: (value) => enteredName = value,
          onSubmitted: (value) => Navigator.of(context).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(''),
            child: const Text('稍後補登'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(enteredName),
            child: const Text('新增'),
          ),
        ],
      ),
    );

    final trimmedName = name?.trim();
    if (trimmedName == null || !mounted) return;

    EmergencyPatient patient;
    try {
      patient = await _apiService.createPatient(
        EmergencyPatient(id: '', name: trimmedName, barcode: barcode),
      );
    } catch (error) {
      _showApiError(error);
      return;
    }
    if (!mounted) return;
    setState(() {
      _patients.add(patient);
      _selectedPatientId = patient.id;
    });
  }

  Future<String?> _scanBarcode() {
    final scanner = widget.barcodeScanner;
    return scanner == null
        ? showBarcodeScannerDialog(context)
        : scanner(context);
  }

  Future<void> _scanNurse() async {
    final barcode = await _scanBarcode();
    if (barcode == null || !mounted) return;
    try {
      final nurse = await _apiService.registerNurseBarcode(barcode);
      if (!mounted) return;
      setState(() => _nurse = nurse);
    } catch (error) {
      _showApiError(error);
    }
  }

  Future<void> _editNurse(EmergencyNurse nurse) async {
    var editedName = nurse.name;
    final formKey = GlobalKey<FormState>();
    final updatedName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('補登護理師姓名'),
        content: Form(
          key: formKey,
          child: TextFormField(
            autofocus: true,
            initialValue: nurse.name,
            maxLength: 255,
            decoration: const InputDecoration(labelText: '護理師姓名'),
            onSaved: (value) => editedName = value?.trim() ?? '',
            validator: (value) =>
                value == null || value.trim().isEmpty ? '請輸入護理師姓名' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              formKey.currentState!.save();
              Navigator.of(context).pop(editedName);
            },
            child: const Text('儲存'),
          ),
        ],
      ),
    );
    if (updatedName == null || !mounted) return;
    try {
      final saved = await _apiService.updateNurseName(nurse.id, updatedName);
      if (mounted) setState(() => _nurse = saved);
    } catch (error) {
      _showApiError(error);
    }
  }

  Future<void> _editPatient(EmergencyPatient patient) async {
    var editedName = patient.name;
    var editedBarcode = patient.barcode;
    final formKey = GlobalKey<FormState>();
    final updated = await showDialog<EmergencyPatient>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('編輯病人'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: patient.name,
                decoration: const InputDecoration(labelText: '病人姓名'),
                maxLength: 255,
                onSaved: (value) => editedName = value?.trim() ?? '',
              ),
              TextFormField(
                initialValue: patient.barcode,
                decoration: const InputDecoration(labelText: '病人條碼'),
                maxLength: 255,
                onSaved: (value) => editedBarcode = value?.trim() ?? '',
                validator: (value) =>
                    value == null || value.trim().isEmpty ? '請輸入病人條碼' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              formKey.currentState!.save();
              Navigator.of(context).pop(
                EmergencyPatient(
                  id: patient.id,
                  name: editedName,
                  barcode: editedBarcode,
                ),
              );
            },
            child: const Text('儲存'),
          ),
        ],
      ),
    );
    if (updated == null || !mounted) return;

    try {
      final saved = await _apiService.updatePatient(updated);
      if (!mounted) return;
      setState(() {
        final index = _patients.indexWhere(
          (existing) => existing.id == saved.id,
        );
        if (index >= 0) _patients[index] = saved;
      });
    } catch (error) {
      _showApiError(error);
    }
  }

  Future<void> _deletePatient(EmergencyPatient patient) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('刪除病人'),
        content: Text('確定刪除「${patient.displayName}」？若病人已有急救紀錄，系統會拒絕刪除並保留病歷。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('刪除'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;

    final patientId = patient.serverId;
    if (patientId == null) {
      _showApiError(const ApiException('病人資料缺少有效的伺服器 ID'));
      return;
    }
    try {
      await _apiService.deletePatient(patientId);
      if (!mounted) return;
      setState(() {
        _patients.removeWhere((existing) => existing.id == patient.id);
        _records.remove(patient.id);
        _emergencyLogIds.remove(patient.id);
        _startingPatients.remove(patient.id);
        _epinephrineSecondsRemaining.remove(patient.id);
        _epinephrineDoseCounts.remove(patient.id);
        _epinephrineLastDoses.remove(patient.id);
        _epinephrineReminderStoppedPatients.remove(patient.id);
        _completedEmergencyPatients.remove(patient.id);
        if (_selectedPatientId == patient.id) {
          _selectedPatientId = _patients.isEmpty ? '' : _patients.first.id;
        }
      });
      if (_epinephrineSecondsRemaining.isEmpty) {
        _epinephrineTicker?.cancel();
        _epinephrineTicker = null;
      }
    } catch (error) {
      _showApiError(error);
    }
  }

  void _addRecord(String title, String category) {
    if (title == '急救開始情形') {
      unawaited(_beginEmergency());
      return;
    }

    if (category == '藥物') {
      unawaited(_addMedicationRecord(title));
      return;
    }

    if (const {'同步電擊', '去顫電擊', 'Endo', 'IV Fluid'}.contains(title)) {
      unawaited(_addTreatmentRecord(title, category));
      return;
    }

    if (title == '呼叫醫師') {
      unawaited(_addDoctorCallRecord());
      return;
    }

    _recordAction(title, category);
  }

  Future<void> _addDoctorCallRecord() async {
    final patient = _selectedPatient;
    final emergencyLogId = _emergencyLogIds[patient.id];
    if (emergencyLogId == null) {
      _showApiError(const ApiException('請先開始急救，再記錄醫師呼叫與到達時間'));
      return;
    }

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const DoctorCallDialog(),
    );
    if (result == null || !mounted) return;

    final calls = result['calls'] as Map<String, dynamic>;
    final arrivals = result['arrivals'] as Map<String, dynamic>;
    final timestamp = DateTime.now();
    final details = <String>[];
    for (final section in [('呼叫', calls), ('到達', arrivals)]) {
      for (final entry in section.$2.entries) {
        final values = Map<String, String>.from(entry.value as Map);
        final time = values['time'];
        if (time != null) {
          details.add(
            '${_doctorRoleName(entry.key)}${section.$1} '
            '${_formatDoctorTime(time)}',
          );
        } else {
          details.add('${_doctorRoleName(entry.key)}${section.$1}');
        }
      }
    }

    try {
      await _apiService.saveDoctorCalls(
        emergencyLogId,
        calls: calls,
        arrivals: arrivals,
      );
      if (details.isNotEmpty) {
        await _apiService.addIntervention(emergencyLogId, {
          'timestamp': timestamp.toIso8601String(),
          'logTemplate': '通報: ${details.join('、')}',
        });
      }
      await _refreshCompleteRecord(patient.id, emergencyLogId);
    } catch (error) {
      _showApiError(error);
    }
  }

  String _formatDoctorTime(String value) {
    final time = DateTime.parse(value).toLocal();
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}:'
        '${time.second.toString().padLeft(2, '0')}';
  }

  String _doctorRoleName(String role) => switch (role) {
    'resident' => '住院醫師',
    'chief' => '總醫師',
    'attending' => '主治醫師',
    'anesthesiologist' => '麻醉科醫師',
    'emergencyTeam' => '急救小組',
    'other' => '其他',
    _ => role,
  };

  Future<void> _addTreatmentRecord(String title, String category) async {
    final values = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => TreatmentValueDialog(treatment: title),
    );
    if (values == null || !mounted) return;

    final details = _formatTreatmentDetails(title, values);
    _recordAction(title, category, details: details.isEmpty ? null : details);
  }

  String _formatTreatmentDetails(String title, Map<String, String> values) {
    String valueFor(String key) => values[key]?.trim() ?? '';

    return switch (title) {
      '同步電擊' || '去顫電擊' => [
        if (valueFor('energy').isNotEmpty) '${valueFor('energy')} 焦耳',
        if (valueFor('times').isNotEmpty) '${valueFor('times')} 次',
      ].join('，'),
      'Endo' => [
        if (valueFor('tubeSize').isNotEmpty)
          '放置 ${valueFor('tubeSize')} mm 氣管內管',
        if (valueFor('fixationLength').isNotEmpty)
          '固定 ${valueFor('fixationLength')} cm',
        '予氧氣 Ambu Bagging',
      ].join('，'),
      'IV Fluid' =>
        valueFor('volume').isEmpty ? '' : '建立輸液 ${valueFor('volume')} ML',
      _ => '',
    };
  }

  void _recordAction(String title, String category, {String? details}) {
    final timestamp = DateTime.now();
    final patient = _selectedPatient;
    final recordTitle = details == null ? title : '$title（$details）';
    if (category == '急救結果') {
      _completedEmergencyPatients.add(patient.id);
      _stopEpinephrineReminder(patient.id);
    }
    setState(() {
      _records
          .putIfAbsent(_selectedPatientId, () => [])
          .insert(
            0,
            EmergencyRecord(
              timestamp: timestamp,
              title: recordTitle,
              category: category,
            ),
          );
    });
    unawaited(
      _syncRecord(patient, title, category, timestamp, details: details),
    );
  }

  Future<bool> _beginEmergency() async {
    final patient = _selectedPatient;
    final assessment = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const EmergencyStartDialog(),
    );
    if (assessment == null || !mounted) return false;
    if (patient.serverId == null) {
      _showApiError(const ApiException('病人資料缺少有效的伺服器 ID'));
      return false;
    }
    if (!_startingPatients.add(patient.id)) return false;

    final timestamp = DateTime.now();
    try {
      var emergencyLogId = _emergencyLogIds[patient.id];
      if (emergencyLogId == null) {
        emergencyLogId = await _apiService.createEmergencyLog(
          patientId: patient.serverId!,
          startTime: timestamp,
        );
        _emergencyLogIds[patient.id] = emergencyLogId;
      }
      await _apiService.saveInitialAssessment(emergencyLogId, assessment);
      if (!mounted) return false;

      setState(() {
        _records
            .putIfAbsent(patient.id, () => [])
            .insert(
              0,
              EmergencyRecord(
                timestamp: timestamp,
                title: '急救開始情形',
                category: '系統紀錄',
              ),
            );
      });
      try {
        await _refreshCompleteRecord(patient.id, emergencyLogId);
      } catch (error) {
        _showApiError(error);
      }
      return true;
    } catch (error) {
      _showApiError(error);
      return false;
    } finally {
      _startingPatients.remove(patient.id);
    }
  }

  Future<void> _addMedicationRecord(String title) async {
    final patient = _selectedPatient;
    final emergencyLogId = _emergencyLogIds[patient.id];
    if (emergencyLogId == null) {
      _showApiError(const ApiException('請先按「急救開始情形」開始急救，再記錄藥物'));
      return;
    }

    final isCustom = title == '其他';
    final medication = isCustom
        ? await showDialog<Map<String, dynamic>>(
            context: context,
            barrierDismissible: false,
            builder: (_) => const CustomMedicationDialog(),
          )
        : await _showMedicationDialog(title);
    if (medication == null || !mounted) return;

    final medicationName = medication['name'] as String? ?? title;
    final dosageUnit = medication['unit'] as String? ?? 'amp';
    final timestamp = DateTime.now();
    try {
      await _apiService.addIntervention(emergencyLogId, {
        'timestamp': timestamp.toIso8601String(),
        'logTemplate': isCustom
            ? '藥物: $medicationName（單位：$dosageUnit）'
            : '藥物: $title',
        'dosage': medication['dosage'],
      });
      await _refreshCompleteRecord(patient.id, emergencyLogId);
      if (title == 'Epinephrine') {
        _epinephrineReminderStoppedPatients.remove(patient.id);
        _scheduleEpinephrineReminder(patient.id);
      }
    } catch (error) {
      _showApiError(error);
    }
  }

  Future<void> _syncRecord(
    EmergencyPatient patient,
    String title,
    String category,
    DateTime timestamp, {
    String? details,
  }) async {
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
        await _apiService.addIntervention(emergencyLogId, {
          'timestamp': timestamp.toIso8601String(),
          'logTemplate':
              '$category: $title${details == null ? '' : '（$details）'}',
        });
      }
      await _refreshCompleteRecord(patient.id, emergencyLogId);
    } catch (error) {
      _showApiError(error);
    }
  }

  Future<Map<String, dynamic>?> _showMedicationDialog(String title) {
    final initialDosage = title == 'Epinephrine'
        ? _formatDosage(_epinephrineLastDoses[_selectedPatientId] ?? 1)
        : '1';
    return showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MedicationDosageDialog(
        medicationName: title,
        initialDosage: initialDosage,
      ),
    );
  }

  void _scheduleEpinephrineReminder(String patientId) {
    if (_epinephrineReminderStoppedPatients.contains(patientId) ||
        _completedEmergencyPatients.contains(patientId)) {
      return;
    }
    _epinephrineSecondsRemaining[patientId] = 3 * 60;
    _epinephrineTicker ??= Timer.periodic(
      const Duration(seconds: 1),
      (_) => _updateEpinephrineCountdowns(),
    );
    if (mounted) setState(() {});
  }

  void _stopEpinephrineReminder(String patientId) {
    _epinephrineReminderStoppedPatients.add(patientId);
    _epinephrineSecondsRemaining.remove(patientId);
    if (_epinephrineSecondsRemaining.isEmpty) {
      _epinephrineTicker?.cancel();
      _epinephrineTicker = null;
    }
  }

  void _updateEpinephrineCountdowns() {
    if (!mounted) return;
    for (final patientId in _epinephrineSecondsRemaining.keys.toList()) {
      final remaining = _epinephrineSecondsRemaining[patientId]!;
      if (remaining > 0) {
        _epinephrineSecondsRemaining[patientId] = remaining - 1;
      }
    }
    setState(() {});
    if (_activeEpinephrineReminderPatientId != null) return;
    final duePatients = _epinephrineSecondsRemaining.entries
        .where((entry) => entry.value <= 0)
        .map((entry) => entry.key)
        .toList();
    if (duePatients.isNotEmpty) {
      final duePatientId = duePatients.contains(_selectedPatientId)
          ? _selectedPatientId
          : duePatients.first;
      unawaited(_showEpinephrineReminder(duePatientId));
    }
  }

  Future<void> _showEpinephrineReminder(String patientId) async {
    if (_activeEpinephrineReminderPatientId != null ||
        !_epinephrineSecondsRemaining.containsKey(patientId)) {
      return;
    }
    _activeEpinephrineReminderPatientId = patientId;
    _epinephrineSecondsRemaining.remove(patientId);
    try {
      final result = await showDialog<Map<String, dynamic>>(
        context: context,
        barrierDismissible: false,
        builder: (_) => EpinephrineReminderDialog(
          nextDoseCount: (_epinephrineDoseCounts[patientId] ?? 0) + 1,
          lastDose: _epinephrineLastDoses[patientId] ?? 1,
          onReminderSound: widget.epinephrineReminderSound,
        ),
      );
      if (!mounted) return;
      final dosage = (result?['dosage'] as num?)?.toDouble();
      if (dosage == null) {
        _stopEpinephrineReminder(patientId);
        setState(() {});
        return;
      }
      if (!await _recordEpinephrineReminderDose(patientId, dosage)) {
        _scheduleEpinephrineReminder(patientId);
      }
    } finally {
      _activeEpinephrineReminderPatientId = null;
    }
  }

  Future<bool> _recordEpinephrineReminderDose(
    String patientId,
    double dosage,
  ) async {
    final emergencyLogId = _emergencyLogIds[patientId];
    if (emergencyLogId == null) {
      _showApiError(const ApiException('請先開始急救，再記錄 Epinephrine 給藥'));
      return false;
    }
    try {
      await _apiService.addIntervention(emergencyLogId, {
        'timestamp': DateTime.now().toIso8601String(),
        'logTemplate': '藥物: Epinephrine',
        'dosage': dosage,
      });
      await _refreshCompleteRecord(patientId, emergencyLogId);
      if (mounted) _scheduleEpinephrineReminder(patientId);
      return true;
    } catch (error) {
      _showApiError(error);
      return false;
    }
  }

  String _formatDosage(double dosage) => dosage == dosage.roundToDouble()
      ? dosage.toInt().toString()
      : dosage.toString();

  String? _selectedEpinephrineCountdown() {
    final seconds = _epinephrineSecondsRemaining[_selectedPatientId];
    if (seconds == null) return null;
    final minutesText = (seconds ~/ 60).toString().padLeft(2, '0');
    final secondsText = (seconds % 60).toString().padLeft(2, '0');
    return '$minutesText:$secondsText';
  }

  Future<Map<String, dynamic>?> _showAssessmentDialog({
    required bool initial,
  }) => showDialog<Map<String, dynamic>>(
    context: context,
    builder: (_) =>
        initial ? const VitalSignsDialog() : const EmergencyEndDialog(),
  );

  Future<void> _refreshCompleteRecord(
    String patientId,
    int emergencyLogId,
  ) async {
    final complete = await _apiService.findCompleteRecord(emergencyLogId);
    final entries = await _apiService.findInterventions(emergencyLogId);
    final epinephrineEntries =
        entries
            .where(
              (entry) =>
                  entry['logTemplate']?.toString() == '藥物: Epinephrine' &&
                  entry['dosage'] is num,
            )
            .toList()
          ..sort((left, right) {
            final leftTime =
                DateTime.tryParse(left['timestamp']?.toString() ?? '') ??
                DateTime.fromMillisecondsSinceEpoch(0);
            final rightTime =
                DateTime.tryParse(right['timestamp']?.toString() ?? '') ??
                DateTime.fromMillisecondsSinceEpoch(0);
            return rightTime.compareTo(leftTime);
          });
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
              ? template
                    .substring(template.indexOf(': ') + 2)
                    .replaceFirst(RegExp(r'（單位：.*）$'), '')
              : template.isEmpty
              ? '急救紀錄'
              : template,
          category: _categoryForTemplate(template),
          serverId: (entry['id'] as num?)?.toInt(),
          dosage: (entry['dosage'] as num?)?.toDouble(),
          dosageUnit:
              RegExp(r'（單位：(.*)）$').firstMatch(template)?.group(1) ?? 'amp',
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
      setState(() {
        _records[patientId] = merged;
        _epinephrineDoseCounts[patientId] = epinephrineEntries.length;
        if (epinephrineEntries.isEmpty) {
          _epinephrineLastDoses.remove(patientId);
        } else {
          _epinephrineLastDoses[patientId] =
              (epinephrineEntries.first['dosage'] as num).toDouble();
        }
      });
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
          content: Text('後端請求失敗：$error'),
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
              onEditPatient: _editPatient,
              onDeletePatient: _deletePatient,
              nurse: _nurse,
              onScanNurse: _scanNurse,
              onEditNurse: _editNurse,
              onSettingsPressed: _openSettings,
            ),
          ),
          const VerticalDivider(width: 1, thickness: 1, color: _dividerColor),
          Expanded(
            child: EmergencyActionPanel(
              config: _actionConfig,
              patientId: _selectedPatient.id,
              patientName: _selectedPatient.displayName,
              recordCount: selectedRecords.length,
              latestRecordTitle: latestRecordTitle,
              epinephrineCountdown: _selectedEpinephrineCountdown(),
              onRecordAction: _addRecord,
              onStartEmergency: _beginEmergency,
            ),
          ),
        ],
      );
    }

    if (constraints.maxWidth >= 760) {
      return Column(
        children: [
          SizedBox(
            height: 140,
            child: PatientTimePanel(
              compact: true,
              patients: _patients,
              selectedPatientId: _selectedPatientId,
              onPatientSelected: _selectPatient,
              onAddPatient: _addPatient,
              onEditPatient: _editPatient,
              onDeletePatient: _deletePatient,
              nurse: _nurse,
              onScanNurse: _scanNurse,
              onEditNurse: _editNurse,
              onSettingsPressed: _openSettings,
            ),
          ),
          const Divider(height: 1, color: _dividerColor),
          Expanded(
            child: EmergencyActionPanel(
              config: _actionConfig,
              patientId: _selectedPatient.id,
              patientName: _selectedPatient.displayName,
              recordCount: selectedRecords.length,
              latestRecordTitle: latestRecordTitle,
              epinephrineCountdown: _selectedEpinephrineCountdown(),
              onRecordAction: _addRecord,
              onStartEmergency: _beginEmergency,
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 140,
          child: PatientTimePanel(
            compact: true,
            patients: _patients,
            selectedPatientId: _selectedPatientId,
            onPatientSelected: _selectPatient,
            onAddPatient: _addPatient,
            onEditPatient: _editPatient,
            onDeletePatient: _deletePatient,
            nurse: _nurse,
            onScanNurse: _scanNurse,
            onEditNurse: _editNurse,
            onSettingsPressed: _openSettings,
          ),
        ),
        const Divider(height: 1, color: _dividerColor),
        Expanded(
          child: EmergencyActionPanel(
            config: _actionConfig,
            patientId: _selectedPatient.id,
            patientName: _selectedPatient.displayName,
            recordCount: selectedRecords.length,
            latestRecordTitle: latestRecordTitle,
            epinephrineCountdown: _selectedEpinephrineCountdown(),
            onRecordAction: _addRecord,
            onStartEmergency: _beginEmergency,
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
                onEditPatient: _editPatient,
                onDeletePatient: _deletePatient,
                nurse: _nurse,
                onScanNurse: _scanNurse,
                onEditNurse: _editNurse,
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
                    height: 140,
                    child: PatientTimePanel(
                      patients: _patients,
                      selectedPatientId: _selectedPatientId,
                      onPatientSelected: _selectPatient,
                      onAddPatient: _addPatient,
                      onEditPatient: _editPatient,
                      onDeletePatient: _deletePatient,
                      nurse: _nurse,
                      onScanNurse: _scanNurse,
                      onEditNurse: _editNurse,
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
                                patientName: _selectedPatient.displayName,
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
