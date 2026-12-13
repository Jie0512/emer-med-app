package com.emermed.app.service;

import com.emermed.app.dto.EmergencyLogSummary;
import com.emermed.app.entity.EmergencyLog;
import com.emermed.app.entity.Patient;
import com.emermed.app.repository.EmergencyLogRepository;
import com.emermed.app.repository.PatientRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class PatientServiceTest {

    @Mock
    private PatientRepository patientRepository;

    @Mock
    private EmergencyLogRepository emergencyLogRepository;

    @InjectMocks
    private PatientService patientService;

    @Test
    void updateMapsRequestFieldsOntoTheExistingPatient() {
        Patient existing = patient(7, "Old name", "OLD-7");
        Patient request = patient(null, " New name ", " NEW-7 ");
        when(patientRepository.findById(7)).thenReturn(Optional.of(existing));
        when(patientRepository.save(existing)).thenReturn(existing);

        Patient updated = patientService.update(7, request);

        assertEquals(7, updated.getId());
        assertEquals("New name", updated.getName());
        assertEquals("NEW-7", updated.getBarcode());
        verify(patientRepository).save(existing);
    }

    @Test
    void updateAllowsBarcodeToBeRemoved() {
        Patient existing = patient(7, "Patient", "OLD-7");
        Patient request = patient(null, "Patient", null);
        when(patientRepository.findById(7)).thenReturn(Optional.of(existing));
        when(patientRepository.save(existing)).thenReturn(existing);

        Patient updated = patientService.update(7, request);

        assertNull(updated.getBarcode());
        verify(patientRepository, never()).existsByBarcodeAndIdNot(any(), any());
        verify(patientRepository).save(existing);
    }

    @Test
    void createAllowsPatientNameToBeAddedLater() {
        Patient request = patient(null, "  ", " P-8 ");
        when(patientRepository.existsByBarcode("P-8")).thenReturn(false);
        when(patientRepository.save(any(Patient.class))).thenAnswer(invocation -> {
            Patient saved = invocation.getArgument(0);
            saved.setId(8);
            return saved;
        });

        Patient created = patientService.create(request);

        assertEquals(8, created.getId());
        assertNull(created.getName());
        assertEquals("P-8", created.getBarcode());
    }

    @Test
    void createAllowsBarcodeToBeAddedLater() {
        Patient request = patient(null, "Patient 9", null);
        when(patientRepository.save(any(Patient.class))).thenAnswer(invocation -> {
            Patient saved = invocation.getArgument(0);
            saved.setId(9);
            return saved;
        });

        Patient created = patientService.create(request);

        assertEquals(9, created.getId());
        assertEquals("Patient 9", created.getName());
        assertNull(created.getBarcode());
        verify(patientRepository, never()).existsByBarcode(any());
    }

    @Test
    void createRejectsARepeatedBarcode() {
        Patient request = patient(null, null, "P-8");
        when(patientRepository.existsByBarcode("P-8")).thenReturn(true);

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> patientService.create(request)
        );

        assertEquals(HttpStatus.CONFLICT, exception.getStatusCode());
        verify(patientRepository, never()).save(any(Patient.class));
    }

    @Test
    void deleteRejectsPatientsWithEmergencyRecords() {
        Patient existing = patient(7, "Patient", "P-7");
        when(patientRepository.findByIdForUpdate(7)).thenReturn(Optional.of(existing));
        when(emergencyLogRepository.existsByPatient_Id(7)).thenReturn(true);

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> patientService.delete(7)
        );

        assertEquals(HttpStatus.CONFLICT, exception.getStatusCode());
        verify(patientRepository, never()).delete(existing);
    }

    @Test
    void deleteRemovesPatientsWithoutEmergencyRecords() {
        Patient existing = patient(7, "Patient", "P-7");
        when(patientRepository.findByIdForUpdate(7)).thenReturn(Optional.of(existing));
        when(emergencyLogRepository.existsByPatient_Id(7)).thenReturn(false);

        patientService.delete(7);

        verify(patientRepository).delete(existing);
    }

    @Test
    void findEmergencyLogsReturnsSummariesInRepositoryOrder() {
        when(patientRepository.existsById(7)).thenReturn(true);
        EmergencyLog first = emergencyLog(10, "2026-01-01T10:00:00");
        EmergencyLog second = emergencyLog(15, "2026-02-01T10:00:00");
        when(emergencyLogRepository.findByPatient_IdOrderByIdAsc(7))
                .thenReturn(java.util.List.of(first, second));

        var result = patientService.findEmergencyLogs(7);

        assertEquals(2, result.size());
        assertEquals(10, result.get(0).id());
        assertEquals("2026-01-01T10:00:00", result.get(0).startTime());
        assertEquals(15, result.get(1).id());
        verify(emergencyLogRepository).findByPatient_IdOrderByIdAsc(7);
    }

    @Test
    void findEmergencyLogsRejectsUnknownPatient() {
        when(patientRepository.existsById(7)).thenReturn(false);

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> patientService.findEmergencyLogs(7)
        );

        assertEquals(HttpStatus.NOT_FOUND, exception.getStatusCode());
    }

    private Patient patient(Integer id, String name, String barcode) {
        Patient patient = new Patient();
        patient.setId(id);
        patient.setName(name);
        patient.setBarcode(barcode);
        return patient;
    }

    private EmergencyLog emergencyLog(Integer id, String startTime) {
        EmergencyLog emergencyLog = new EmergencyLog();
        emergencyLog.setId(id);
        emergencyLog.setStartTime(startTime);
        emergencyLog.setIsStop(1);
        return emergencyLog;
    }
}
