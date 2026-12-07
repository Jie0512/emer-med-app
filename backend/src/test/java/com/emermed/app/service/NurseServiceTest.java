package com.emermed.app.service;

import com.emermed.app.entity.Nurse;
import com.emermed.app.repository.NurseRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class NurseServiceTest {

    @Mock
    private NurseRepository nurseRepository;

    @InjectMocks
    private NurseService nurseService;

    @Test
    void registeringAnExistingBarcodeReturnsTheExistingNurse() {
        Nurse existing = nurse(4, null, "N-4");
        when(nurseRepository.findByBarcode("N-4")).thenReturn(Optional.of(existing));

        Nurse result = nurseService.registerBarcode(" N-4 ");

        assertSame(existing, result);
        verify(nurseRepository, never()).save(any(Nurse.class));
    }

    @Test
    void registeringANewBarcodeCreatesANurseWithoutAName() {
        when(nurseRepository.findByBarcode("N-5")).thenReturn(Optional.empty());
        when(nurseRepository.save(any(Nurse.class))).thenAnswer(invocation -> {
            Nurse saved = invocation.getArgument(0);
            saved.setId(5);
            return saved;
        });

        Nurse result = nurseService.registerBarcode(" N-5 ");

        assertEquals(5, result.getId());
        assertEquals("N-5", result.getBarcode());
        assertNull(result.getName());
    }

    @Test
    void updateNameStoresTheTrimmedName() {
        Nurse existing = nurse(4, null, "N-4");
        when(nurseRepository.findById(4)).thenReturn(Optional.of(existing));
        when(nurseRepository.save(existing)).thenReturn(existing);

        Nurse result = nurseService.updateName(4, " Nurse Name ");

        assertEquals("Nurse Name", result.getName());
        verify(nurseRepository).save(existing);
    }

    private Nurse nurse(Integer id, String name, String barcode) {
        Nurse nurse = new Nurse();
        nurse.setId(id);
        nurse.setName(name);
        nurse.setBarcode(barcode);
        return nurse;
    }
}
