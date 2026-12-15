import '../models/emergency_patient.dart';

class EmergencyOieExport {
  static String build({
    required EmergencyEpisode? episode,
    required List<EmergencyRecord> records,
    Map<String, dynamic>? initialAssessment,
    Map<String, dynamic>? outcomeAssessment,
    Map<String, dynamic>? emergencyLog,
  }) {
    final interventions = _formatInterventions(records);
    final startTime = episode?.startTime == null
        ? ''
        : _formatTime(episode!.startTime!, includeSeconds: true);
    final doctorCalls = _formatDoctorCalls(emergencyLog);
    final numberedInterventions = [
      for (var index = 0; index < interventions.length; index++)
        '(${index + 1}) ${interventions[index]}',
    ].join(' ');
    final interventionText = numberedInterventions;

    return [
      'O：${_formatObservation(initialAssessment)}',
      if (doctorCalls.isNotEmpty) doctorCalls,
      'I：開始急救時間：$startTime$interventionText',
      _formatEvaluation(episode, outcomeAssessment),
    ].join('\n');
  }

  static String _formatObservation(Map<String, dynamic>? assessment) {
    final gcs = _value(assessment, 'gcs');
    final normalizedGcs = gcs.replaceAll(RegExp(r'\s+'), '');
    final pupilSize = _formatPupilSize(_value(assessment, 'pupilSize'));
    final pulse = _formatPulse(assessment?['hasPulse']);
    final heartbeat = _value(assessment, 'heartbeat');
    final heartRate = _value(assessment, 'heartRate');
    final bloodPressure = _value(assessment, 'bloodPressure');

    return 'GCS:$normalizedGcs，pupil size：$pupilSize，脈搏跳動：$pulse，'
        '心律：$heartbeat，心跳：$heartRate，'
        '血壓：$bloodPressure';
  }

  static String _formatPupilSize(String value) {
    final matches = RegExp(
      r'(\d+(?:\.\d+)?)\s*mm\s*([+\-±])',
      caseSensitive: false,
    ).allMatches(value).toList();
    if (matches.length >= 2) {
      final leftSize = matches[0].group(1);
      final leftResponse = matches[0].group(2);
      final rightSize = matches[1].group(1);
      final rightResponse = matches[1].group(2);
      return '${leftSize}mm/${rightSize}mm($leftResponse/$rightResponse)';
    }
    return value;
  }

  static String _formatPulse(Object? value) {
    if (value == 1 || value == '1' || value == true) return '有';
    if (value == 0 || value == '0' || value == false) return '無';
    final text = value?.toString().trim() ?? '';
    if (text == '有' || text == '無' || text == '測不到') return text;
    return '';
  }

  static String _formatEvaluation(
    EmergencyEpisode? episode,
    Map<String, dynamic>? assessment,
  ) {
    if (assessment == null) return '沒有 E 紀錄';
    final pulse = _formatPulse(assessment['hasPulse']);
    final heartRate = _value(assessment, 'heartRate');
    final bloodPressure = _value(assessment, 'bloodPressure');
    final destination = _value(assessment, 'destination');
    final result = episode?.outcome ?? '';
    final endTime = episode?.endTime == null
        ? ''
        : _formatDateTime(episode!.endTime!);
    return 'E：急救結果：$result，急救結束時間：$endTime，脈搏跳動：$pulse，'
        '心跳：$heartRate，血壓：$bloodPressure，急救後去處：$destination。';
  }

  static List<String> _formatInterventions(List<EmergencyRecord> records) {
    final actions = <_TimedAction>[];
    final medications = <String, List<EmergencyRecord>>{};

    for (final record in records) {
      if (record.category == '系統紀錄' || record.category == '急救結果') {
        continue;
      }
      if (record.category == '通報') continue;
      if (record.category == '藥物') {
        final key = '${record.title}\u0000${record.dosageUnit}';
        medications.putIfAbsent(key, () => []).add(record);
        continue;
      }

      final parsed = _parseActionTitle(record.title);
      final key = parsed.$1;
      final grouped = actions.firstWhere(
        (action) => action.key == key,
        orElse: () {
          final action = _TimedAction(key: key, timestamp: record.timestamp);
          actions.add(action);
          return action;
        },
      );
      grouped.add(parsed.$2, record.timestamp);
    }

    for (final group in medications.values) {
      group.sort((left, right) => left.timestamp.compareTo(right.timestamp));
      final first = group.first;
      final unit = first.dosageUnit.trim();
      final doseGroups = <double?, List<DateTime>>{};
      for (final record in group) {
        doseGroups.putIfAbsent(record.dosage, () => []).add(record.timestamp);
      }
      final doses = doseGroups.entries
          .map((entry) {
            final dose = entry.key == null
                ? ''
                : '${_formatDose(entry.key!)}$unit';
            final times = entry.value.map(_formatTime).join('、');
            return '${dose.isEmpty ? '' : '$dose at '}$times';
          })
          .join('，');
      final total = group
          .where((record) => record.dosage != null)
          .fold<double>(0, (sum, record) => sum + record.dosage!);
      final hasDose = group.any((record) => record.dosage != null);
      final totalText = hasDose ? ' 共${_formatDose(total)}$unit' : '';
      actions.add(
        _TimedAction(
          key: first.title,
          timestamp: first.timestamp,
          fixedText: '${first.title} $doses$totalText',
        ),
      );
    }

    actions.sort((left, right) => left.timestamp.compareTo(right.timestamp));
    return actions.map((action) => action.toText()).toList();
  }

  static (String, String) _parseActionTitle(String title) {
    final detailMatch = RegExp(r'^(.*?)（(.*)）$').firstMatch(title);
    if (detailMatch == null) return (title, '');
    final action = detailMatch.group(1)?.trim() ?? title;
    final details = detailMatch.group(2)?.replaceAll(RegExp(r'[\s，,]'), '');
    return (action, details ?? '');
  }

  static String _formatDoctorCalls(Map<String, dynamic>? emergencyLog) {
    if (emergencyLog == null) return '';
    const roles = [
      ('resident', '住院醫師'),
      ('anesthesiologist', '麻醉科醫師'),
      ('emergencyTeam', '急救小組'),
      ('other', '其他'),
    ];
    final calls = <String>[];
    for (final (key, label) in roles) {
      final value = _value(emergencyLog, '${key}Call');
      final time = _value(emergencyLog, '${key}CallTime');
      if (value.isEmpty && time.isEmpty) continue;
      final callTime = DateTime.tryParse(time);
      calls.add(
        '$label: ${time.isEmpty
            ? value
            : callTime == null
            ? time
            : _formatTime(callTime, includeSeconds: true)}',
      );
    }
    return calls.isEmpty ? '' : '呼叫醫師: ${calls.join('，')}';
  }

  static String _formatTime(DateTime time, {bool includeSeconds = false}) {
    final localTime = time.toLocal();
    final hour = localTime.hour.toString().padLeft(2, '0');
    final minute = localTime.minute.toString().padLeft(2, '0');
    if (!includeSeconds) return '$hour:$minute';
    final second = localTime.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }

  static String _formatDateTime(DateTime time) {
    final localTime = time.toLocal();
    return '${localTime.year.toString().padLeft(4, '0')}/'
        '${localTime.month.toString().padLeft(2, '0')}/'
        '${localTime.day.toString().padLeft(2, '0')} '
        '${_formatTime(localTime, includeSeconds: true)}';
  }

  static String _formatDose(double dose) => dose == dose.truncateToDouble()
      ? dose.toStringAsFixed(0)
      : dose.toString();

  static String _value(Map<String, dynamic>? assessment, String key) =>
      assessment?[key]?.toString().trim() ?? '';
}

class _TimedAction {
  _TimedAction({required this.key, required this.timestamp, this.fixedText});

  final String key;
  DateTime timestamp;
  final String? fixedText;
  final Map<String, List<DateTime>> details = {};

  void add(String detail, DateTime time) {
    details.putIfAbsent(detail, () => []).add(time);
    if (time.isBefore(timestamp)) timestamp = time;
  }

  String toText() {
    if (fixedText != null) return fixedText!;
    if (details.isEmpty) return key;
    final orderedDetails = details.entries.toList()
      ..sort((left, right) => left.value.first.compareTo(right.value.first));
    final variants = orderedDetails.indexed
        .map((indexedEntry) {
          final (index, entry) = indexedEntry;
          final orderedTimes = [...entry.value]..sort();
          final times = orderedTimes
              .map(EmergencyOieExport._formatTime)
              .join('、');
          final description = entry.key.isEmpty
              ? key
              : index == 0
              ? '$key ${entry.key}'
              : entry.key;
          return '$description at $times';
        })
        .join('，');
    return variants;
  }
}
