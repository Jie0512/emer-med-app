package com.emermed.app.service;

import com.emermed.app.entity.Patient;
import com.emermed.app.repository.PatientRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class PatientService {
    private final PatientRepository patientRepository;

    public PatientService(PatientRepository patientRepository) {
        this.patientRepository = patientRepository;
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

    @Transactional
    public Patient create(Patient patient) {
        if (patient.getName() == null || patient.getName().isBlank()) {
            throw new IllegalArgumentException("Patient name is required");
        }
        if (patient.getBarcode() == null || patient.getBarcode().isBlank()) {
            throw new IllegalArgumentException("Patient barcode is required");
        }
        patient.setId(null);
        return patientRepository.save(patient);
    }
}
