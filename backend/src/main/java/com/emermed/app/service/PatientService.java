package com.emermed.app.service;

import com.emermed.app.dto.EmergencyLogSummary;
import com.emermed.app.entity.EmergencyLog;
import com.emermed.app.entity.Patient;
import com.emermed.app.repository.EmergencyLogRepository;
import com.emermed.app.repository.PatientRepository;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

@Service
public class PatientService {
    private final PatientRepository patientRepository;
    private final EmergencyLogRepository emergencyLogRepository;

    public PatientService(
            PatientRepository patientRepository,
            EmergencyLogRepository emergencyLogRepository
    ) {
        this.patientRepository = patientRepository;
        this.emergencyLogRepository = emergencyLogRepository;
    }

    @Transactional(readOnly = true)
    public List<Patient> findAll() {
        return patientRepository.findAll();
    }

    @Transactional(readOnly = true)
    public List<Patient> search(String name, String barcode) {
        if ((name == null || name.isBlank()) && (barcode == null || barcode.isBlank())) {
            return findAll();
        }
        if (name != null && !name.isBlank()) {
            String trimmedName = name.trim();
            List<Patient> result = patientRepository.findByNameContainingIgnoreCase(trimmedName);
            if (barcode != null && !barcode.isBlank()) {
                String trimmedBarcode = barcode.trim();
                result.removeIf(patient -> patient.getBarcode() == null
                        || !patient.getBarcode().contains(trimmedBarcode));
            }
            return result;
        }
        return patientRepository.findByBarcodeContaining(barcode.trim());
    }

    @Transactional(readOnly = true)
    public List<EmergencyLogSummary> findEmergencyLogs(Integer patientId) {
        if (!patientRepository.existsById(patientId)) {
            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND,
                    "Patient not found: " + patientId
            );
        }
        return emergencyLogRepository.findByPatient_IdOrderByIdAsc(patientId)
                .stream()
                .map(this::toSummary)
                .toList();
    }

    @Transactional
    public Patient create(Patient patient) {
        validate(patient);
        String barcode = normalizeBarcode(patient.getBarcode());
        if (barcode != null && patientRepository.existsByBarcode(barcode)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Patient barcode already exists");
        }
        patient.setId(null);
        patient.setName(normalizeName(patient.getName()));
        patient.setBarcode(barcode);
        return patientRepository.save(patient);
    }

    @Transactional
    public Patient update(Integer id, Patient patient) {
        validate(patient);
        Patient existing = patientRepository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Patient not found: " + id
                ));
        String barcode = normalizeBarcode(patient.getBarcode());
        if (barcode != null && patientRepository.existsByBarcodeAndIdNot(barcode, id)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Patient barcode already exists");
        }
        existing.setName(normalizeName(patient.getName()));
        existing.setBarcode(barcode);
        return patientRepository.save(existing);
    }

    @Transactional
    public void delete(Integer id) {
        Patient patient = patientRepository.findByIdForUpdate(id)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Patient not found: " + id
                ));
        if (emergencyLogRepository.existsByPatient_Id(id)) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "Cannot delete a patient with emergency records"
            );
        }
        patientRepository.delete(patient);
    }

    private void validate(Patient patient) {
        if (patient == null) {
            throw new IllegalArgumentException("Patient request is required");
        }
        if (patient.getName() != null && patient.getName().trim().length() > 255) {
            throw new IllegalArgumentException("Patient name must be at most 255 characters");
        }
        if (patient.getBarcode() != null && patient.getBarcode().trim().length() > 255) {
            throw new IllegalArgumentException("Patient barcode must be at most 255 characters");
        }
    }

    private String normalizeBarcode(String barcode) {
        return barcode == null || barcode.isBlank() ? null : barcode.trim();
    }

    private String normalizeName(String name) {
        return name == null || name.isBlank() ? null : name.trim();
    }

    private EmergencyLogSummary toSummary(EmergencyLog emergencyLog) {
        return new EmergencyLogSummary(
                emergencyLog.getId(),
                emergencyLog.getStartTime(),
                emergencyLog.getEndTime(),
                emergencyLog.getOutcome(),
                emergencyLog.getIsStop()
        );
    }
}
