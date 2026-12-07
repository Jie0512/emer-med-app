package com.emermed.app.service;

import com.emermed.app.entity.Nurse;
import com.emermed.app.repository.NurseRepository;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class NurseService {
    private final NurseRepository nurseRepository;

    public NurseService(NurseRepository nurseRepository) {
        this.nurseRepository = nurseRepository;
    }

    @Transactional
    public Nurse registerBarcode(String barcode) {
        String normalizedBarcode = normalizeBarcode(barcode);
        return nurseRepository.findByBarcode(normalizedBarcode).orElseGet(() -> {
            Nurse nurse = new Nurse();
            nurse.setBarcode(normalizedBarcode);
            return nurseRepository.save(nurse);
        });
    }

    @Transactional
    public Nurse updateName(Integer id, String name) {
        if (name == null || name.isBlank()) {
            throw new IllegalArgumentException("Nurse name is required");
        }
        String normalizedName = name.trim();
        if (normalizedName.length() > 255) {
            throw new IllegalArgumentException("Nurse name must be at most 255 characters");
        }
        Nurse nurse = nurseRepository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Nurse not found: " + id
                ));
        nurse.setName(normalizedName);
        return nurseRepository.save(nurse);
    }

    private String normalizeBarcode(String barcode) {
        if (barcode == null || barcode.isBlank()) {
            throw new IllegalArgumentException("Nurse barcode is required");
        }
        String normalizedBarcode = barcode.trim();
        if (normalizedBarcode.length() > 255) {
            throw new IllegalArgumentException("Nurse barcode must be at most 255 characters");
        }
        return normalizedBarcode;
    }
}
