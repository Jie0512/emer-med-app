import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:emer_med_app/models/emergency_patient.dart';
import 'package:emer_med_app/services/api_service.dart';

void main() {
  test('API service sends the MVP requests and parses the responses', () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      switch ('${request.method} ${request.url.path}') {
        case 'GET /api/patients':
          return _jsonResponse([
            {'id': 12, 'name': '病人甲', 'barcode': 'P-12'},
          ]);
        case 'POST /api/patients':
          return _jsonResponse({
            'id': 13,
            'name': '病人乙',
            'barcode': 'P-13',
          }, 201);
        case 'POST /api/emergency-logs':
          return _jsonResponse({'id': 42}, 201);
        case 'POST /api/emergency-logs/42/log-i':
          return _jsonResponse({'id': 9}, 201);
        case 'GET /api/emergency-logs/42/log-i':
          return _jsonResponse([
            {'id': 9, 'timestamp': '2026-01-01T10:00:00'},
          ]);
        case 'GET /api/emergency-logs/42/complete':
          return _jsonResponse({
            'emergencyLog': {'id': 42},
            'initialAssessment': null,
            'interventions': [
              {'id': 9},
            ],
            'outcomeAssessment': null,
          });
        default:
          return _jsonResponse({});
      }
    });
    final api = ApiService(client: client);
    addTearDown(api.close);

    final patients = await api.findPatients(name: '病人');
    expect(patients.single, isA<EmergencyPatient>());
    expect(patients.single.serverId, 12);

    final created = await api.createPatient(
      const EmergencyPatient(id: '', name: '病人乙', barcode: 'P-13'),
    );
    expect(created.serverId, 13);

    final emergencyLogId = await api.createEmergencyLog(
      patientId: 12,
      startTime: DateTime.parse('2026-01-01T10:00:00'),
    );
    expect(emergencyLogId, 42);
    await api.saveInitialAssessment(42, {'bloodPressure': '120/80'});
    await api.addIntervention(42, {
      'timestamp': '2026-01-01T10:00:00',
      'dosage': 1.5,
      'levophed': 0.2,
      'dopamin': 0.3,
      'fentanyl': 0.4,
      'dormicum': 0.5,
    });
    expect((await api.findInterventions(42)).single['id'], 9);
    await api.endEmergency(
      42,
      endTime: DateTime.parse('2026-01-01T10:10:00'),
      outcome: '恢復循環',
    );
    await api.saveOutcomeAssessment(42, {'destination': '恢復循環'});
    expect((await api.findCompleteRecord(42))['emergencyLog'], isA<Map>());

    expect(requests.map((request) => '${request.method} ${request.url.path}'), [
      'GET /api/patients',
      'POST /api/patients',
      'POST /api/emergency-logs',
      'PUT /api/emergency-logs/42/initial-assessment',
      'POST /api/emergency-logs/42/log-i',
      'GET /api/emergency-logs/42/log-i',
      'PUT /api/emergency-logs/42/end',
      'PUT /api/emergency-logs/42/outcome-assessment',
      'GET /api/emergency-logs/42/complete',
    ]);
    final intervention = jsonDecode(requests[4].body) as Map<String, dynamic>;
    expect(intervention['dosage'], 1.5);
    expect(intervention['levophed'], 0.2);
    expect(intervention['dopamin'], 0.3);
    expect(intervention['fentanyl'], 0.4);
    expect(intervention['dormicum'], 0.5);
  });

  test('API errors are surfaced with the server message', () async {
    final api = ApiService(
      client: MockClient(
        (_) async => _jsonResponse({'message': 'Patient not found'}, 400),
      ),
    );
    addTearDown(api.close);

    await expectLater(
      api.findPatients(),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          'Patient not found',
        ),
      ),
    );
  });
}

http.Response _jsonResponse(Object body, [int statusCode = 200]) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}
