import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/emergency_nurse.dart';
import '../models/emergency_patient.dart';

class ApiService {
  ApiService({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _ownsClient = client == null,
      baseUrl = baseUrl ?? _defaultBaseUrl;

  static const _defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080/api',
  );

  final http.Client _client;
  final bool _ownsClient;
  final String baseUrl;
  static const _timeout = Duration(seconds: 3);

  Future<List<EmergencyPatient>> findPatients({
    String? name,
    String? barcode,
  }) async {
    final uri = Uri.parse('$baseUrl/patients').replace(
      queryParameters: {
        if (name != null && name.isNotEmpty) 'name': name,
        if (barcode != null && barcode.isNotEmpty) 'barcode': barcode,
      },
    );
    final response = await _client.get(uri).timeout(_timeout);
    final body = _decodeResponse(response);
    if (body is! List) {
      throw const ApiException('病人 API 回傳格式錯誤');
    }
    return body
        .map(
          (item) =>
              EmergencyPatient.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<List<EmergencyEpisode>> findEmergencyLogs(int patientId) async {
    final body = await _request('GET', '/patients/$patientId/emergency-logs');
    if (body is! List) {
      throw const ApiException('急救紀錄清單 API 回傳格式錯誤');
    }
    return body
        .map(
          (item) =>
              EmergencyEpisode.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<EmergencyPatient?> findPatientByBarcode(String barcode) async {
    final normalizedBarcode = barcode.trim().toLowerCase();
    final matches = (await findPatients(barcode: barcode))
        .where(
          (patient) =>
              patient.barcode?.trim().toLowerCase() == normalizedBarcode,
        )
        .toList();
    if (matches.length > 1) {
      throw const ApiException('同一病人條碼對應到多筆資料，請先整理病人資料');
    }
    return matches.isEmpty ? null : matches.single;
  }

  Future<EmergencyPatient> createPatient(EmergencyPatient patient) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl/patients'),
          headers: _jsonHeaders,
          body: jsonEncode(patient.toJson()),
        )
        .timeout(_timeout);
    final body = _decodeResponse(response);
    if (body is! Map) {
      throw const ApiException('新增病人 API 回傳格式錯誤');
    }
    return EmergencyPatient.fromJson(Map<String, dynamic>.from(body));
  }

  Future<EmergencyPatient> updatePatient(EmergencyPatient patient) async {
    final patientId = patient.serverId;
    if (patientId == null) {
      throw const ApiException('病人資料缺少有效的伺服器 ID');
    }
    final body = await _request(
      'PUT',
      '/patients/$patientId',
      data: patient.toJson(),
    );
    if (body is! Map) {
      throw const ApiException('更新病人 API 回傳格式錯誤');
    }
    return EmergencyPatient.fromJson(Map<String, dynamic>.from(body));
  }

  Future<void> deletePatient(int patientId) async {
    await _request('DELETE', '/patients/$patientId');
  }

  Future<void> deleteEmergencyLog(int emergencyLogId) async {
    await _request('DELETE', '/emergency-logs/$emergencyLogId');
  }

  Future<void> deleteIntervention(
    int emergencyLogId,
    int interventionId,
  ) async {
    await _request(
      'DELETE',
      '/emergency-logs/$emergencyLogId/log-i/$interventionId',
    );
  }

  Future<EmergencyNurse> registerNurseBarcode(String barcode) async {
    final body = await _request(
      'POST',
      '/nurses/scan',
      data: {'barcode': barcode},
    );
    if (body is! Map) {
      throw const ApiException('護理師掃碼 API 回傳格式錯誤');
    }
    return EmergencyNurse.fromJson(Map<String, dynamic>.from(body));
  }

  Future<EmergencyNurse> updateNurseName(int nurseId, String name) async {
    final body = await _request(
      'PUT',
      '/nurses/$nurseId',
      data: {'name': name},
    );
    if (body is! Map) {
      throw const ApiException('更新護理師姓名 API 回傳格式錯誤');
    }
    return EmergencyNurse.fromJson(Map<String, dynamic>.from(body));
  }

  Future<int> createEmergencyLog({
    required int patientId,
    int? nurseId,
    required DateTime startTime,
  }) async {
    final body = await _request(
      'POST',
      '/emergency-logs',
      data: {
        'patientId': patientId,
        'nurseId': nurseId,
        'startTime': startTime.toIso8601String(),
      },
    );
    if (body is! Map || body['id'] is! num) {
      throw const ApiException('建立急救紀錄 API 未回傳有效的紀錄 ID');
    }
    return (body['id'] as num).toInt();
  }

  Future<void> saveInitialAssessment(
    int emergencyLogId,
    Map<String, dynamic> assessment,
  ) async {
    await _request(
      'PUT',
      '/emergency-logs/$emergencyLogId/initial-assessment',
      data: assessment,
    );
  }

  Future<void> saveDoctorCalls(
    int emergencyLogId, {
    required Map<String, dynamic> calls,
    required Map<String, dynamic> arrivals,
  }) async {
    await _request(
      'PUT',
      '/emergency-logs/$emergencyLogId/doctor-calls',
      data: {'calls': calls, 'arrivals': arrivals},
    );
  }

  Future<Map<String, dynamic>> addIntervention(
    int emergencyLogId,
    Map<String, dynamic> intervention,
  ) async {
    final body = await _request(
      'POST',
      '/emergency-logs/$emergencyLogId/log-i',
      data: intervention,
    );
    if (body is! Map) {
      throw const ApiException('處置紀錄 API 回傳格式錯誤');
    }
    return Map<String, dynamic>.from(body);
  }

  Future<List<Map<String, dynamic>>> findInterventions(
    int emergencyLogId,
  ) async {
    final body = await _request('GET', '/emergency-logs/$emergencyLogId/log-i');
    if (body is! List) {
      throw const ApiException('處置紀錄 API 回傳格式錯誤');
    }
    return body.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Future<void> endEmergency(
    int emergencyLogId, {
    required DateTime endTime,
    required String outcome,
    int isStop = 1,
  }) async {
    await _request(
      'PUT',
      '/emergency-logs/$emergencyLogId/end',
      data: {
        'endTime': endTime.toIso8601String(),
        'outcome': outcome,
        'isStop': isStop,
      },
    );
  }

  Future<void> saveOutcomeAssessment(
    int emergencyLogId,
    Map<String, dynamic> assessment,
  ) async {
    await _request(
      'PUT',
      '/emergency-logs/$emergencyLogId/outcome-assessment',
      data: assessment,
    );
  }

  Future<Map<String, dynamic>> findCompleteRecord(int emergencyLogId) async {
    final body = await _request(
      'GET',
      '/emergency-logs/$emergencyLogId/complete',
    );
    if (body is! Map) {
      throw const ApiException('完整急救紀錄 API 回傳格式錯誤');
    }
    return Map<String, dynamic>.from(body);
  }

  void close() {
    if (_ownsClient) _client.close();
  }

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? data,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final response = switch (method) {
      'GET' => await _client.get(uri).timeout(_timeout),
      'POST' =>
        await _client
            .post(uri, headers: _jsonHeaders, body: jsonEncode(data))
            .timeout(_timeout),
      'PUT' =>
        await _client
            .put(uri, headers: _jsonHeaders, body: jsonEncode(data))
            .timeout(_timeout),
      'DELETE' => await _client.delete(uri).timeout(_timeout),
      _ => throw ArgumentError.value(
        method,
        'method',
        'Unsupported HTTP method',
      ),
    };
    return _decodeResponse(response);
  }

  dynamic _decodeResponse(http.Response response) {
    final dynamic body;
    try {
      body = response.body.isEmpty ? null : jsonDecode(response.body);
    } on FormatException {
      throw ApiException('伺服器回傳無法解析的資料（HTTP ${response.statusCode}）');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = body is Map ? body['message'] : null;
      throw ApiException(
        message?.toString() ?? 'API 請求失敗（HTTP ${response.statusCode}）',
        statusCode: response.statusCode,
      );
    }
    return body;
  }

  static const _jsonHeaders = {'Content-Type': 'application/json'};
}

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
