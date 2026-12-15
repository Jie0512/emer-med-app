import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
import '../../widgets/emergency/template_value_dialog.dart';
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
  static const _treatmentActionsPreferenceKey = 'treatment_actions_v1';
  static const _medicationActionsPreferenceKey = 'medication_actions_v1';
  late final ApiService _apiService;
  var _actionConfig = const EmergencyActionConfig();
  var _isHistoryDrawerOpen = false;
  var _isAddingPatient = false;
  final List<EmergencyPatient> _patients = [];
  EmergencyNurse? _nurse;
  var _selectedPatientId = '';
  final Map<int, List<EmergencyRecord>> _records = {};
  final Map<int, Map<String, dynamic>> _initialAssessments = {};
  final Map<int, Map<String, dynamic>> _outcomeAssessments = {};
  final Map<int, Map<String, dynamic>> _emergencyLogs = {};
  final Map<String, List<EmergencyEpisode>> _episodes = {};
  final Map<String, List<EmergencyRecord>> _pendingRecords = {};
  final Map<String, int> _selectedEpisodeIds = {};
  final Map<String, int> _emergencyLogIds = {};
  final Set<String> _startingPatients = {};
  final Map<String, int> _epinephrineSecondsRemaining = {};
  final Map<String, int> _epinephrineDoseCounts = {};
  final Map<String, double> _epinephrineLastDoses = {};
  final Set<String> _epinephrineReminderStoppedPatients = {};
  final Map<String, Map<String, int>> _medicationSecondsRemaining = {};
  final Map<String, Map<String, int>> _medicationDoseCounts = {};
  final Map<String, Map<String, double>> _medicationLastDoses = {};
  final Map<String, Map<String, MedicationAction>> _medicationReminderActions =
      {};
  final Set<String> _completedEmergencyPatients = {};
  Timer? _epinephrineTicker;
  String? _activeEpinephrineReminderPatientId;
  String? _activeMedicationReminderKey;

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? ApiService();
    unawaited(_loadPatients());
    unawaited(_loadActionDefinitions());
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
    unawaited(
      _loadPatientEpisodes(patientId).catchError((error) {
        _showApiError(error);
      }),
    );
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
      await _loadPatientEpisodes(patients.first.id);
    } catch (error) {
      _showApiError(error);
    }
  }

  Future<void> _loadPatientEpisodes(
    String patientId, {
    int? preferredEpisodeId,
  }) async {
    final patient = _patients.firstWhere((item) => item.id == patientId);
    final patientServerId = patient.serverId;
    if (patientServerId == null) {
      throw const ApiException('病人資料缺少有效的伺服器 ID');
    }

    final episodes = await _apiService.findEmergencyLogs(patientServerId)
      ..sort((left, right) {
        final leftTime =
            left.startTime ?? DateTime.fromMillisecondsSinceEpoch(0);
        final rightTime =
            right.startTime ?? DateTime.fromMillisecondsSinceEpoch(0);
        final timeOrder = leftTime.compareTo(rightTime);
        return timeOrder == 0 ? left.id.compareTo(right.id) : timeOrder;
      });
    final activeEpisodes = episodes.where((episode) => episode.isActive);
    final activeEpisode = activeEpisodes.isEmpty ? null : activeEpisodes.last;
    final selectedEpisodeId =
        episodes.any((episode) => episode.id == preferredEpisodeId)
        ? preferredEpisodeId
        : episodes.any(
            (episode) => episode.id == _selectedEpisodeIds[patientId],
          )
        ? _selectedEpisodeIds[patientId]
        : activeEpisode?.id ?? (episodes.isEmpty ? null : episodes.last.id);

    if (!mounted) return;
    setState(() {
      _episodes[patientId] = episodes;
      if (activeEpisode == null) {
        _emergencyLogIds.remove(patientId);
        if (episodes.isNotEmpty &&
            (episodes.last.endTime != null || episodes.last.isStop == 1)) {
          _completedEmergencyPatients.add(patientId);
        } else {
          _completedEmergencyPatients.remove(patientId);
        }
      } else {
        _emergencyLogIds[patientId] = activeEpisode.id;
        _completedEmergencyPatients.remove(patientId);
      }
      if (selectedEpisodeId == null) {
        _selectedEpisodeIds.remove(patientId);
      } else {
        _selectedEpisodeIds[patientId] = selectedEpisodeId;
      }
    });

    if (selectedEpisodeId != null) {
      await _refreshCompleteRecord(patientId, selectedEpisodeId);
    }
  }

  void _selectEmergencyEpisode(String patientId, int episodeId) {
    if (!(_episodes[patientId] ?? const []).any(
      (episode) => episode.id == episodeId,
    )) {
      return;
    }
    setState(() => _selectedEpisodeIds[patientId] = episodeId);
    unawaited(
      _refreshCompleteRecord(patientId, episodeId).catchError((error) {
        _showApiError(error);
      }),
    );
  }

  bool _canRecordEmergencyAction(String patientId) {
    final activeEpisodeId = _emergencyLogIds[patientId];
    if (activeEpisodeId == null) {
      if ((_episodes[patientId] ?? const []).isEmpty) return true;
      _showApiError(const ApiException('請先開始急救，再新增急救紀錄'));
      return false;
    }
    if (_selectedEpisodeIds[patientId] != activeEpisodeId) {
      _showApiError(const ApiException('目前正在查看過去的急救紀錄，請切回進行中的紀錄再新增處置'));
      return false;
    }
    return true;
  }

  Future<void> _addPatient() async {
    if (_isAddingPatient) return;
    _isAddingPatient = true;
    try {
      final patient = await _apiService.createPatient(
        EmergencyPatient(
          id: '',
          name: _nextDefaultPatientName(),
          barcode: null,
        ),
      );
      if (!mounted) return;
      setState(() => _patients.add(patient));
      _selectPatient(patient.id);
    } catch (error) {
      _showApiError(error);
    } finally {
      _isAddingPatient = false;
    }
  }

  String _nextDefaultPatientName() {
    var nextNumber = _patients.length + 1;
    for (final patient in _patients) {
      final match = RegExp(r'^病人(\d+)$').firstMatch(patient.name.trim());
      final number = int.tryParse(match?.group(1) ?? '');
      if (number != null && number >= nextNumber) {
        nextNumber = number + 1;
      }
    }
    while (_patients.any((patient) => patient.name.trim() == '病人$nextNumber')) {
      nextNumber++;
    }
    return '病人$nextNumber';
  }

  Future<void> _scanPatientBarcode(EmergencyPatient patient) async {
    final barcode = await _scanBarcode();
    if (barcode == null || !mounted) return;
    final normalizedBarcode = barcode.trim();
    if (normalizedBarcode.isEmpty) return;

    try {
      final existing = await _apiService.findPatientByBarcode(
        normalizedBarcode,
      );
      if (!mounted) return;
      if (existing != null) {
        if (!_patients.any((item) => item.id == existing.id)) {
          setState(() => _patients.add(existing));
        }
        _selectPatient(existing.id);
        return;
      }

      final updated = await _apiService.updatePatient(
        EmergencyPatient(
          id: patient.id,
          name: patient.name,
          barcode: normalizedBarcode,
        ),
      );
      if (!mounted) return;
      setState(() {
        final index = _patients.indexWhere((item) => item.id == updated.id);
        if (index == -1) {
          _patients.add(updated);
        } else {
          _patients[index] = updated;
        }
      });
      _selectPatient(updated.id);
    } catch (error) {
      _showApiError(error);
    }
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
                key: ValueKey('edit-patient-name-${patient.id}'),
                initialValue: patient.name,
                decoration: const InputDecoration(labelText: '病人姓名'),
                maxLength: 255,
                onSaved: (value) => editedName = value?.trim() ?? '',
              ),
              TextFormField(
                key: ValueKey('edit-patient-barcode-${patient.id}'),
                initialValue: patient.barcode ?? '',
                decoration: const InputDecoration(labelText: '病人條碼'),
                maxLength: 255,
                onSaved: (value) => editedBarcode = value?.trim() ?? '',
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
            key: ValueKey('edit-patient-save-${patient.id}'),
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
      final removedRecordIds = {
        ...?_episodes[patient.id]?.map((episode) => episode.id),
      };
      final activeId = _emergencyLogIds[patient.id];
      if (activeId != null) removedRecordIds.add(activeId);
      final remainingPatients = _patients
          .where((existing) => existing.id != patient.id)
          .toList();
      final nextPatientId = _selectedPatientId == patient.id
          ? (remainingPatients.isEmpty ? '' : remainingPatients.first.id)
          : _selectedPatientId;
      setState(() {
        _patients.removeWhere((existing) => existing.id == patient.id);
        _episodes.remove(patient.id);
        _pendingRecords.remove(patient.id);
        for (final episodeId in removedRecordIds) {
          _records.remove(episodeId);
        }
        _selectedEpisodeIds.remove(patient.id);
        _emergencyLogIds.remove(patient.id);
        _startingPatients.remove(patient.id);
        _epinephrineSecondsRemaining.remove(patient.id);
        _epinephrineDoseCounts.remove(patient.id);
        _epinephrineLastDoses.remove(patient.id);
        _epinephrineReminderStoppedPatients.remove(patient.id);
        _medicationSecondsRemaining.remove(patient.id);
        _medicationDoseCounts.remove(patient.id);
        _medicationLastDoses.remove(patient.id);
        _medicationReminderActions.remove(patient.id);
        _completedEmergencyPatients.remove(patient.id);
        _selectedPatientId = nextPatientId;
      });
      if (nextPatientId.isNotEmpty) _selectPatient(nextPatientId);
      if (_epinephrineSecondsRemaining.isEmpty) {
        _cancelReminderTickerIfIdle();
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
    if (title == '急救結束情形') {
      unawaited(_addEmergencyEndAssessment());
      return;
    }
    if (!_canRecordEmergencyAction(_selectedPatient.id)) return;

    if (category == '藥物') {
      unawaited(_addMedicationRecord(title));
      return;
    }

    if (category == '急救措施') {
      final action = _actionConfig.treatmentActions.firstWhere(
        (item) => item.name == title,
        orElse: () => TreatmentAction(name: title),
      );
      if (action.recordTemplate.isNotEmpty) {
        unawaited(_addCustomTreatmentRecord(action));
        return;
      }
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

  Future<void> _addEmergencyEndAssessment() async {
    final patient = _selectedPatient;
    final activeEmergencyLogId = _emergencyLogIds[patient.id];
    final emergencyLogId =
        activeEmergencyLogId ?? _selectedEpisodeIds[patient.id];
    if (emergencyLogId == null ||
        (activeEmergencyLogId == null &&
            !_completedEmergencyPatients.contains(patient.id))) {
      _showApiError(const ApiException('請先開始急救，再填寫急救結束情形'));
      return;
    }
    if (activeEmergencyLogId != null &&
        _selectedEpisodeIds[patient.id] != activeEmergencyLogId) {
      _showApiError(const ApiException('目前正在查看過去的急救紀錄，請切回進行中的紀錄再填寫'));
      return;
    }

    final assessment = await _showAssessmentDialog(initial: false);
    if (assessment == null || !mounted) return;

    try {
      if (activeEmergencyLogId != null) {
        await _apiService.endEmergency(
          emergencyLogId,
          endTime: DateTime.now(),
          outcome: assessment['destination'] as String? ?? '急救結束',
        );
      }
      await _apiService.saveOutcomeAssessment(emergencyLogId, assessment);
      _stopAllMedicationReminders(patient.id);
      _emergencyLogIds.remove(patient.id);
      _completedEmergencyPatients.add(patient.id);
      await _loadPatientEpisodes(
        patient.id,
        preferredEpisodeId: emergencyLogId,
      );
    } catch (error) {
      _showApiError(error);
    }
  }

  Future<void> _addDoctorCallRecord() async {
    final patient = _selectedPatient;
    final emergencyLogId = _emergencyLogIds[patient.id];
    if (emergencyLogId == null) {
      _showApiError(const ApiException('請先開始急救，再記錄醫師呼叫與到達時間'));
      return;
    }
    if (!_canRecordEmergencyAction(patient.id)) return;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const DoctorCallDialog(),
    );
    if (result == null || !mounted) return;
    if (!_canRecordEmergencyAction(patient.id)) return;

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

  Future<void> _addCustomTreatmentRecord(TreatmentAction action) async {
    var recordText = action.recordTemplate;
    if (RegExp(r'\{([^{}]+)\}').hasMatch(recordText)) {
      final completedText = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (_) => TemplateValueDialog(template: recordText),
      );
      if (completedText == null || !mounted) return;
      recordText = completedText;
    }

    _recordAction(action.name, '急救措施', details: recordText);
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
    final emergencyLogId = _emergencyLogIds[patient.id];
    if (!_canRecordEmergencyAction(patient.id)) return;
    final recordTitle = details == null ? title : '$title（$details）';
    if (category == '急救結果') {
      _completedEmergencyPatients.add(patient.id);
      _stopAllMedicationReminders(patient.id);
    }
    setState(() {
      final records = emergencyLogId == null
          ? _pendingRecords.putIfAbsent(patient.id, () => [])
          : _records.putIfAbsent(emergencyLogId, () => []);
      records.insert(
        0,
        EmergencyRecord(
          timestamp: timestamp,
          title: recordTitle,
          category: category,
        ),
      );
    });
    if (emergencyLogId != null) {
      unawaited(
        _syncRecord(patient, title, category, timestamp, details: details),
      );
    }
  }

  Future<bool> _beginEmergency() async {
    final patient = _selectedPatient;
    if (_emergencyLogIds.containsKey(patient.id)) {
      _showApiError(const ApiException('此病人已有進行中的急救紀錄，請先完成目前急救'));
      return false;
    }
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
      final emergencyLogId = await _apiService.createEmergencyLog(
        patientId: patient.serverId!,
        startTime: timestamp,
      );
      _emergencyLogIds[patient.id] = emergencyLogId;
      _selectedEpisodeIds[patient.id] = emergencyLogId;
      _completedEmergencyPatients.remove(patient.id);
      _epinephrineReminderStoppedPatients.remove(patient.id);
      await _apiService.saveInitialAssessment(emergencyLogId, assessment);
      if (!mounted) return false;

      setState(() {
        _records
            .putIfAbsent(emergencyLogId, () => [])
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
        await _loadPatientEpisodes(
          patient.id,
          preferredEpisodeId: emergencyLogId,
        );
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
    if (!_canRecordEmergencyAction(patient.id)) return;

    final action = _actionConfig.medicationActions.firstWhere(
      (item) => item.name == title,
      orElse: () => MedicationAction(name: title),
    );
    final isCustom = title == '其他';
    final medication = isCustom
        ? await showDialog<Map<String, dynamic>>(
            context: context,
            barrierDismissible: false,
            builder: (_) => const CustomMedicationDialog(),
          )
        : await _showMedicationDialog(title, unit: action.unit);
    if (medication == null || !mounted) return;
    if (!_canRecordEmergencyAction(patient.id)) return;

    final medicationName = medication['name'] as String? ?? title;
    final dosageUnit = medication['unit'] as String? ?? action.unit;
    final timestamp = DateTime.now();
    try {
      if (!_canRecordEmergencyAction(patient.id)) return;
      final logTemplate = isCustom
          ? '藥物: $medicationName（單位：$dosageUnit）'
          : dosageUnit == 'amp'
          ? '藥物: $title'
          : '藥物: $title（單位：$dosageUnit）';
      await _apiService.addIntervention(emergencyLogId, {
        'timestamp': timestamp.toIso8601String(),
        'logTemplate': logTemplate,
        'dosage': medication['dosage'],
      });
      await _refreshCompleteRecord(patient.id, emergencyLogId);
      if (title == 'Epinephrine') {
        _epinephrineReminderStoppedPatients.remove(patient.id);
        _scheduleEpinephrineReminder(patient.id);
      } else if (action.countdownEnabled) {
        _scheduleMedicationReminder(
          patient.id,
          action,
          (medication['dosage'] as num).toDouble(),
        );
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
      if (emergencyLogId == null || !_canRecordEmergencyAction(patient.id)) {
        return;
      }

      if (title == '新增血壓 / 心跳') {
        final assessment = await _showAssessmentDialog(initial: true);
        if (assessment == null) return;
        await _apiService.saveInitialAssessment(emergencyLogId, assessment);
        await _apiService.addIntervention(emergencyLogId, {
          'timestamp': timestamp.toIso8601String(),
          'logTemplate': '生命徵象: $title',
        });
      } else if (category == '急救結果') {
        await _apiService.endEmergency(
          emergencyLogId,
          endTime: timestamp,
          outcome: title,
        );
        await _apiService.saveOutcomeAssessment(emergencyLogId, {
          'destination': title,
        });
        _stopAllMedicationReminders(patient.id);
        _emergencyLogIds.remove(patient.id);
        _completedEmergencyPatients.add(patient.id);
      } else {
        await _apiService.addIntervention(emergencyLogId, {
          'timestamp': timestamp.toIso8601String(),
          'logTemplate':
              '$category: $title${details == null ? '' : '（$details）'}',
        });
      }
      if (category == '急救結果' || title == '急救結束情形') {
        await _loadPatientEpisodes(
          patient.id,
          preferredEpisodeId: emergencyLogId,
        );
      } else {
        await _refreshCompleteRecord(patient.id, emergencyLogId);
      }
    } catch (error) {
      _showApiError(error);
    }
  }

  Future<Map<String, dynamic>?> _showMedicationDialog(
    String title, {
    required String unit,
  }) {
    final initialDosage = title == 'Epinephrine'
        ? _formatDosage(_epinephrineLastDoses[_selectedPatientId] ?? 1)
        : '1';
    return showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MedicationDosageDialog(
        medicationName: title,
        initialDosage: initialDosage,
        unit: unit,
      ),
    );
  }

  void _scheduleEpinephrineReminder(String patientId) {
    if (_epinephrineReminderStoppedPatients.contains(patientId) ||
        _completedEmergencyPatients.contains(patientId)) {
      return;
    }
    final action = _actionConfig.medicationActions.firstWhere(
      (item) => item.name == 'Epinephrine',
      orElse: () => MedicationAction(name: 'Epinephrine'),
    );
    _epinephrineSecondsRemaining[patientId] = action.countdownSeconds;
    _startReminderTicker();
    if (mounted) setState(() {});
  }

  void _scheduleMedicationReminder(
    String patientId,
    MedicationAction action,
    double dosage, {
    bool isNewDose = true,
  }) {
    if (!action.countdownEnabled ||
        _completedEmergencyPatients.contains(patientId)) {
      return;
    }
    _medicationSecondsRemaining.putIfAbsent(patientId, () => {})[action.name] =
        action.countdownSeconds;
    _medicationReminderActions.putIfAbsent(patientId, () => {})[action.name] =
        action;
    if (isNewDose) {
      final doseCounts = _medicationDoseCounts.putIfAbsent(patientId, () => {});
      doseCounts[action.name] = (doseCounts[action.name] ?? 0) + 1;
      _medicationLastDoses.putIfAbsent(patientId, () => {})[action.name] =
          dosage;
    }
    _startReminderTicker();
    if (mounted) setState(() {});
  }

  void _startReminderTicker() {
    _epinephrineTicker ??= Timer.periodic(
      const Duration(seconds: 1),
      (_) => _updateEpinephrineCountdowns(),
    );
  }

  void _cancelReminderTickerIfIdle() {
    final hasMedicationCountdown = _medicationSecondsRemaining.values.any(
      (medications) => medications.isNotEmpty,
    );
    if (_epinephrineSecondsRemaining.isEmpty && !hasMedicationCountdown) {
      _epinephrineTicker?.cancel();
      _epinephrineTicker = null;
    }
  }

  void _stopEpinephrineReminder(String patientId) {
    _epinephrineReminderStoppedPatients.add(patientId);
    _epinephrineSecondsRemaining.remove(patientId);
    _cancelReminderTickerIfIdle();
  }

  void _stopAllMedicationReminders(String patientId) {
    _stopEpinephrineReminder(patientId);
    _medicationSecondsRemaining.remove(patientId);
    _medicationDoseCounts.remove(patientId);
    _medicationLastDoses.remove(patientId);
    _medicationReminderActions.remove(patientId);
    _cancelReminderTickerIfIdle();
  }

  void _updateEpinephrineCountdowns() {
    if (!mounted) return;
    for (final patientId in _epinephrineSecondsRemaining.keys.toList()) {
      final remaining = _epinephrineSecondsRemaining[patientId]!;
      if (remaining > 0) {
        _epinephrineSecondsRemaining[patientId] = remaining - 1;
      }
    }
    for (final patientId in _medicationSecondsRemaining.keys.toList()) {
      final remainingByMedication = _medicationSecondsRemaining[patientId]!;
      for (final medicationName in remainingByMedication.keys.toList()) {
        final remaining = remainingByMedication[medicationName]!;
        if (remaining > 0) {
          remainingByMedication[medicationName] = remaining - 1;
        }
      }
    }
    setState(() {});
    if (_activeEpinephrineReminderPatientId != null ||
        _activeMedicationReminderKey != null) {
      return;
    }
    final duePatients = _epinephrineSecondsRemaining.entries
        .where((entry) => entry.value <= 0)
        .map((entry) => entry.key)
        .toList();
    if (duePatients.isNotEmpty) {
      final duePatientId = duePatients.contains(_selectedPatientId)
          ? _selectedPatientId
          : duePatients.first;
      unawaited(_showEpinephrineReminder(duePatientId));
      return;
    }

    final dueMedication = [
      for (final patientEntry in _medicationSecondsRemaining.entries)
        for (final medicationEntry in patientEntry.value.entries)
          if (medicationEntry.value <= 0)
            (patientId: patientEntry.key, medicationName: medicationEntry.key),
    ];
    if (dueMedication.isNotEmpty) {
      final due = dueMedication.firstWhere(
        (entry) => entry.patientId == _selectedPatientId,
        orElse: () => dueMedication.first,
      );
      unawaited(_showMedicationReminder(due.patientId, due.medicationName));
    }
  }

  Future<void> _showEpinephrineReminder(String patientId) async {
    if (_activeEpinephrineReminderPatientId != null ||
        _activeMedicationReminderKey != null ||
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

  Future<void> _showMedicationReminder(
    String patientId,
    String medicationName,
  ) async {
    if (_activeEpinephrineReminderPatientId != null ||
        _activeMedicationReminderKey != null) {
      return;
    }
    final action = _medicationReminderActions[patientId]?[medicationName];
    if (action == null ||
        !(_medicationSecondsRemaining[patientId]?.containsKey(medicationName) ??
            false)) {
      return;
    }

    final reminderKey = _medicationReminderKey(patientId, medicationName);
    _activeMedicationReminderKey = reminderKey;
    _medicationSecondsRemaining[patientId]?.remove(medicationName);
    try {
      final result = await showDialog<Map<String, dynamic>>(
        context: context,
        barrierDismissible: false,
        builder: (_) => EpinephrineReminderDialog(
          keyPrefix: _medicationReminderKeyPrefix(medicationName),
          medicationName: medicationName,
          unit: action.unit,
          nextDoseCount:
              (_medicationDoseCounts[patientId]?[medicationName] ?? 0) + 1,
          lastDose: _medicationLastDoses[patientId]?[medicationName] ?? 1,
          enableAlarm: false,
        ),
      );
      if (!mounted) return;
      final dosage = (result?['dosage'] as num?)?.toDouble();
      if (dosage == null) {
        _medicationReminderActions[patientId]?.remove(medicationName);
        _cancelReminderTickerIfIdle();
        setState(() {});
        return;
      }
      if (!await _recordMedicationReminderDose(patientId, action, dosage)) {
        _scheduleMedicationReminder(
          patientId,
          action,
          _medicationLastDoses[patientId]?[medicationName] ?? dosage,
          isNewDose: false,
        );
      }
    } finally {
      _activeMedicationReminderKey = null;
      _cancelReminderTickerIfIdle();
    }
  }

  Future<bool> _recordMedicationReminderDose(
    String patientId,
    MedicationAction action,
    double dosage,
  ) async {
    final emergencyLogId = _emergencyLogIds[patientId];
    if (emergencyLogId == null) {
      _showApiError(const ApiException('請先開始急救，再記錄藥物給藥'));
      return false;
    }
    try {
      final unit = action.unit.trim().isEmpty ? 'amp' : action.unit.trim();
      await _apiService.addIntervention(emergencyLogId, {
        'timestamp': DateTime.now().toIso8601String(),
        'logTemplate': unit == 'amp'
            ? '藥物: ${action.name}'
            : '藥物: ${action.name}（單位：$unit）',
        'dosage': dosage,
      });
      await _refreshCompleteRecord(patientId, emergencyLogId);
      if (mounted) _scheduleMedicationReminder(patientId, action, dosage);
      return true;
    } catch (error) {
      _showApiError(error);
      return false;
    }
  }

  String _medicationReminderKey(String patientId, String medicationName) =>
      '$patientId\u0000$medicationName';

  String _medicationReminderKeyPrefix(String medicationName) =>
      'medication-${medicationName.hashCode}';

  String _formatDosage(double dosage) => dosage == dosage.roundToDouble()
      ? dosage.toInt().toString()
      : dosage.toString();

  String? _selectedEpinephrineCountdown() {
    final seconds = _epinephrineSecondsRemaining[_selectedPatientId];
    if (seconds == null) return null;
    return _formatCountdown(seconds);
  }

  List<String> _selectedMedicationCountdowns() {
    final secondsByMedication =
        _medicationSecondsRemaining[_selectedPatientId] ?? const {};
    return [
      for (final entry in secondsByMedication.entries)
        if (_medicationReminderActions[_selectedPatientId]?[entry.key] != null)
          '${entry.key} 倒數 ${_formatCountdown(entry.value)}',
    ];
  }

  String _formatCountdown(int seconds) {
    final hoursText = (seconds ~/ 3600).toString().padLeft(2, '0');
    final minutesText = ((seconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final secondsText = (seconds % 60).toString().padLeft(2, '0');
    return '$hoursText:$minutesText:$secondsText';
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
    final initialAssessment = complete['initialAssessment'];
    final outcomeAssessment = complete['outcomeAssessment'];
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
        (_records[emergencyLogId] ?? const <EmergencyRecord>[]).where((record) {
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
        final emergencyLog = complete['emergencyLog'];
        if (emergencyLog is Map) {
          _emergencyLogs[emergencyLogId] = Map<String, dynamic>.from(
            emergencyLog,
          );
        } else {
          _emergencyLogs.remove(emergencyLogId);
        }
        if (initialAssessment is Map) {
          _initialAssessments[emergencyLogId] = Map<String, dynamic>.from(
            initialAssessment,
          );
        } else {
          _initialAssessments.remove(emergencyLogId);
        }
        if (outcomeAssessment is Map) {
          _outcomeAssessments[emergencyLogId] = Map<String, dynamic>.from(
            outcomeAssessment,
          );
        } else {
          _outcomeAssessments.remove(emergencyLogId);
        }
        _records[emergencyLogId] = merged;
        if (_emergencyLogIds[patientId] == emergencyLogId) {
          _epinephrineDoseCounts[patientId] = epinephrineEntries.length;
          if (epinephrineEntries.isEmpty) {
            _epinephrineLastDoses.remove(patientId);
          } else {
            _epinephrineLastDoses[patientId] =
                (epinephrineEntries.first['dosage'] as num).toDouble();
          }
        }
      });
    }
  }

  Future<bool> _deleteEmergencyRecord(
    String patientId,
    int emergencyLogId,
    EmergencyRecord record,
  ) async {
    final interventionId = record.serverId;
    if (interventionId == null) return false;
    try {
      await _apiService.deleteIntervention(emergencyLogId, interventionId);
    } catch (error) {
      _showApiError(error);
      return false;
    }

    if (!mounted) return false;
    setState(() {
      _records[emergencyLogId]?.removeWhere(
        (existing) => existing.serverId == interventionId,
      );
    });
    try {
      await _refreshCompleteRecord(patientId, emergencyLogId);
    } catch (error) {
      _showApiError(error);
    }
    return true;
  }

  Future<bool> _deleteAllEmergencyRecords(
    String patientId,
    int emergencyLogId,
  ) async {
    try {
      await _apiService.deleteEmergencyLog(emergencyLogId);
    } catch (error) {
      _showApiError(error);
      return false;
    }

    if (!mounted) return false;
    final episodes = List<EmergencyEpisode>.of(_episodes[patientId] ?? const [])
      ..removeWhere((episode) => episode.id == emergencyLogId);
    final wasActiveEpisode = _emergencyLogIds[patientId] == emergencyLogId;
    if (wasActiveEpisode) _stopAllMedicationReminders(patientId);
    final remainingActiveEpisodes = episodes.where(
      (episode) => episode.isActive,
    );
    final remainingActiveEpisode = remainingActiveEpisodes.isEmpty
        ? null
        : remainingActiveEpisodes.last;
    final nextEpisodeId =
        episodes.any((episode) => episode.id == _selectedEpisodeIds[patientId])
        ? _selectedEpisodeIds[patientId]
        : remainingActiveEpisode?.id ??
              (episodes.isEmpty ? null : episodes.last.id);
    setState(() {
      _records.remove(emergencyLogId);
      _episodes[patientId] = episodes;
      if (wasActiveEpisode) {
        if (remainingActiveEpisode == null) {
          _emergencyLogIds.remove(patientId);
        } else {
          _emergencyLogIds[patientId] = remainingActiveEpisode.id;
        }
        _epinephrineDoseCounts.remove(patientId);
        _epinephrineLastDoses.remove(patientId);
        _epinephrineReminderStoppedPatients.remove(patientId);
      }
      if (nextEpisodeId == null) {
        _selectedEpisodeIds.remove(patientId);
      } else {
        _selectedEpisodeIds[patientId] = nextEpisodeId;
      }
      if (episodes.isEmpty) {
        _completedEmergencyPatients.remove(patientId);
      } else if (episodes.last.endTime != null || episodes.last.isStop == 1) {
        _completedEmergencyPatients.add(patientId);
      } else {
        _completedEmergencyPatients.remove(patientId);
      }
    });
    if (nextEpisodeId != null) {
      try {
        await _refreshCompleteRecord(patientId, nextEpisodeId);
      } catch (error) {
        _showApiError(error);
      }
    }
    return true;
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
      try {
        final preferences = await SharedPreferences.getInstance();
        final savedTreatments = await preferences.setString(
          _treatmentActionsPreferenceKey,
          jsonEncode(
            updatedConfig.treatmentActions
                .map((action) => action.toJson())
                .toList(),
          ),
        );
        final savedMedications = await preferences.setString(
          _medicationActionsPreferenceKey,
          jsonEncode(
            updatedConfig.medicationActions
                .map((action) => action.toJson())
                .toList(),
          ),
        );
        if (!savedTreatments || !savedMedications) {
          throw StateError('無法儲存本機處置設定');
        }
        if (mounted) setState(() => _actionConfig = updatedConfig);
      } catch (error) {
        _showLocalSettingsError(error);
      }
    }
  }

  Future<void> _loadActionDefinitions() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedTreatments = preferences.getString(
        _treatmentActionsPreferenceKey,
      );
      final savedMedications = preferences.getString(
        _medicationActionsPreferenceKey,
      );
      if (savedTreatments == null && savedMedications == null) return;
      final treatments = savedTreatments == null
          ? null
          : _decodeActionList(savedTreatments, TreatmentAction.fromJson);
      final medications = savedMedications == null
          ? null
          : _decodeActionList(savedMedications, MedicationAction.fromJson);
      if (mounted) {
        setState(
          () => _actionConfig = _actionConfig.copyWith(
            treatmentActions: treatments,
            medicationActions: medications,
          ),
        );
      }
    } catch (error) {
      _showLocalSettingsError(error);
    }
  }

  List<T> _decodeActionList<T>(
    String saved,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final decoded = jsonDecode(saved);
    if (decoded is! List) {
      throw const FormatException('本機處置設定格式錯誤');
    }
    return decoded
        .whereType<Map>()
        .map((action) => fromJson(Map<String, dynamic>.from(action)))
        .toList();
  }

  void _showLocalSettingsError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('處置設定儲存失敗：$error')));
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
              onScanPatientBarcode: _scanPatientBarcode,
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
              medicationCountdowns: _selectedMedicationCountdowns(),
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
              onScanPatientBarcode: _scanPatientBarcode,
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
              medicationCountdowns: _selectedMedicationCountdowns(),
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
            onScanPatientBarcode: _scanPatientBarcode,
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
            medicationCountdowns: _selectedMedicationCountdowns(),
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
                onScanPatientBarcode: _scanPatientBarcode,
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
                      onScanPatientBarcode: _scanPatientBarcode,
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

    final selectedEpisodeId = _selectedEpisodeIds[_selectedPatientId];
    final selectedRecords = selectedEpisodeId == null
        ? _pendingRecords[_selectedPatientId] ?? const <EmergencyRecord>[]
        : _records[selectedEpisodeId] ?? const <EmergencyRecord>[];
    final selectedEpisodes = _episodes[_selectedPatientId] ?? const [];
    EmergencyEpisode? selectedEpisode;
    for (final episode in selectedEpisodes) {
      if (episode.id == selectedEpisodeId) {
        selectedEpisode = episode;
        break;
      }
    }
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
                                records: selectedRecords,
                                selectedEpisode: selectedEpisode,
                                initialAssessment: selectedEpisodeId == null
                                    ? null
                                    : _initialAssessments[selectedEpisodeId],
                                outcomeAssessment: selectedEpisodeId == null
                                    ? null
                                    : _outcomeAssessments[selectedEpisodeId],
                                emergencyLog: selectedEpisodeId == null
                                    ? null
                                    : _emergencyLogs[selectedEpisodeId],
                                episodes: selectedEpisodes,
                                selectedEpisodeId: selectedEpisodeId,
                                onEpisodeSelected: (episodeId) =>
                                    _selectEmergencyEpisode(
                                      _selectedPatientId,
                                      episodeId,
                                    ),
                                onDeleteRecord: selectedEpisodeId == null
                                    ? null
                                    : (record) => _deleteEmergencyRecord(
                                        _selectedPatientId,
                                        selectedEpisodeId,
                                        record,
                                      ),
                                onDeleteAll: selectedEpisodeId == null
                                    ? null
                                    : () => _deleteAllEmergencyRecords(
                                        _selectedPatientId,
                                        selectedEpisodeId,
                                      ),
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
