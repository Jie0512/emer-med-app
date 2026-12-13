import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:emer_med_app/models/emergency_nurse.dart';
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
        case 'PUT /api/patients/13':
          return _jsonResponse({
            'id': 13,
            'name': '病人乙更新',
            'barcode': 'P-13-UPDATED',
          });
        case 'DELETE /api/patients/13':
          return http.Response('', 204);
        case 'POST /api/nurses/scan':
          return _jsonResponse({'id': 4, 'name': null, 'barcode': 'N-4'});
        case 'PUT /api/nurses/4':
          return _jsonResponse({'id': 4, 'name': '護理師甲', 'barcode': 'N-4'});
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
    expect((await api.findPatientByBarcode('P-12'))?.serverId, 12);

    final created = await api.createPatient(
      const EmergencyPatient(id: '', name: '病人乙', barcode: 'P-13'),
    );
    expect(created.serverId, 13);

    final updated = await api.updatePatient(
      const EmergencyPatient(id: '13', name: '病人乙更新', barcode: 'P-13-UPDATED'),
    );
    expect(updated.name, '病人乙更新');
    await api.deletePatient(13);

    final nurse = await api.registerNurseBarcode('N-4');
    expect(nurse, isA<EmergencyNurse>());
    expect(nurse.name, isEmpty);
    final updatedNurse = await api.updateNurseName(4, '護理師甲');
    expect(updatedNurse.name, '護理師甲');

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
      'GET /api/patients',
      'POST /api/patients',
      'PUT /api/patients/13',
      'DELETE /api/patients/13',
      'POST /api/nurses/scan',
      'PUT /api/nurses/4',
      'POST /api/emergency-logs',
      'PUT /api/emergency-logs/42/initial-assessment',
      'POST /api/emergency-logs/42/log-i',
      'GET /api/emergency-logs/42/log-i',
      'PUT /api/emergency-logs/42/end',
      'PUT /api/emergency-logs/42/outcome-assessment',
      'GET /api/emergency-logs/42/complete',
    ]);
    final createdPatient = jsonDecode(requests[2].body) as Map<String, dynamic>;
    expect(createdPatient, {'name': '病人乙', 'barcode': 'P-13'});
    final updatedPatient = jsonDecode(requests[3].body) as Map<String, dynamic>;
    expect(updatedPatient, {'name': '病人乙更新', 'barcode': 'P-13-UPDATED'});
    final scannedNurse = jsonDecode(requests[5].body) as Map<String, dynamic>;
    expect(scannedNurse, {'barcode': 'N-4'});
    final updatedNurseBody =
        jsonDecode(requests[6].body) as Map<String, dynamic>;
    expect(updatedNurseBody, {'name': '護理師甲'});
    final intervention = jsonDecode(requests[9].body) as Map<String, dynamic>;
    expect(intervention['dosage'], 1.5);
    expect(intervention['levophed'], 0.2);
    expect(intervention['dopamin'], 0.3);
    expect(intervention['fentanyl'], 0.4);
    expect(intervention['dormicum'], 0.5);
  });

  test('patient name may be empty until it is known', () async {
    late http.Request request;
    final api = ApiService(
      client: MockClient((incoming) async {
        request = incoming;
        return _jsonResponse({'id': 14, 'name': null, 'barcode': 'P-14'}, 201);
      }),
    );
    addTearDown(api.close);

    final patient = await api.createPatient(
      const EmergencyPatient(id: '', name: '', barcode: 'P-14'),
    );

    expect(patient.name, isEmpty);
    expect(patient.displayName, '待補姓名（P-14）');
    expect(jsonDecode(request.body), {'name': null, 'barcode': 'P-14'});
  });

  test(
    'patient barcode may be attached after the patient is created',
    () async {
      late http.Request request;
      final api = ApiService(
        client: MockClient((incoming) async {
          request = incoming;
          return _jsonResponse({'id': 15, 'name': '病人1', 'barcode': null}, 201);
        }),
      );
      addTearDown(api.close);

      final patient = await api.createPatient(
        const EmergencyPatient(id: '', name: '病人1', barcode: null),
      );

      expect(patient.barcode, isNull);
      expect(patient.displayName, '病人1');
      expect(jsonDecode(request.body), {'name': '病人1', 'barcode': null});
    },
  );

  test('API service lists emergency episodes for a patient', () async {
    late http.Request request;
    final api = ApiService(
      client: MockClient((incoming) async {
        request = incoming;
        return _jsonResponse([
          {
            'id': 42,
            'startTime': '2026-01-01T10:00:00',
            'endTime': '2026-01-01T10:30:00',
            'outcome': '恢復循環',
            'isStop': 1,
          },
          {
            'id': 43,
            'startTime': '2026-02-01T10:00:00',
            'endTime': null,
            'outcome': null,
            'isStop': 0,
          },
        ]);
      }),
    );
    addTearDown(api.close);

    final episodes = await api.findEmergencyLogs(13);

    expect(request.method, 'GET');
    expect(request.url.path, '/api/patients/13/emergency-logs');
    expect(episodes.map((episode) => episode.id), [42, 43]);
    expect(episodes.first.outcome, '恢復循環');
    expect(episodes.first.isActive, isFalse);
    expect(episodes.last.isActive, isTrue);
  });

  test(
    'API service deletes one intervention or an entire emergency log',
    () async {
      final requests = <http.Request>[];
      final api = ApiService(
        client: MockClient((request) async {
          requests.add(request);
          return http.Response('', 204);
        }),
      );
      addTearDown(api.close);

      await api.deleteIntervention(42, 9);
      await api.deleteEmergencyLog(42);

      expect(
        requests.map((request) => '${request.method} ${request.url.path}'),
        [
          'DELETE /api/emergency-logs/42/log-i/9',
          'DELETE /api/emergency-logs/42',
        ],
      );
    },
  );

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
