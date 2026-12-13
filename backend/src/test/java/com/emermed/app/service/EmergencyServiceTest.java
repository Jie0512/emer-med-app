package com.emermed.app.service;

import com.emermed.app.dto.DoctorCallRequest;
import com.emermed.app.entity.EmergencyLog;
import com.emermed.app.entity.LogI;
import com.emermed.app.repository.ButtonStyleRepository;
import com.emermed.app.repository.EmergencyLogRepository;
import com.emermed.app.repository.LogERepository;
import com.emermed.app.repository.LogIRepository;
import com.emermed.app.repository.LogORepository;
import com.emermed.app.repository.NurseRepository;
import com.emermed.app.repository.PatientRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Map;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class EmergencyServiceTest {
    @Mock
    private EmergencyLogRepository emergencyLogRepository;
    @Mock
    private PatientRepository patientRepository;
    @Mock
    private NurseRepository nurseRepository;
    @Mock
    private ButtonStyleRepository buttonStyleRepository;
    @Mock
    private LogIRepository logIRepository;
    @Mock
    private LogORepository logORepository;
    @Mock
    private LogERepository logERepository;
    @InjectMocks
    private EmergencyService emergencyService;

    @Test
    void updateDoctorCallsStoresCallAndArrivalValuesAndTimes() {
        EmergencyLog emergencyLog = new EmergencyLog();
        when(emergencyLogRepository.findById(7)).thenReturn(Optional.of(emergencyLog));
        when(emergencyLogRepository.save(emergencyLog)).thenReturn(emergencyLog);
        DoctorCallRequest request = new DoctorCallRequest(
                Map.of("resident", new DoctorCallRequest.Entry("王醫師", "10:15:00")),
                Map.of("chief", new DoctorCallRequest.Entry("1", "10:20:00"))
        );

        EmergencyLog result = emergencyService.updateDoctorCalls(7, request);

        assertEquals("王醫師", result.getResidentCall());
        assertEquals("10:15:00", result.getResidentCallTime());
        assertEquals("1", result.getChiefArrive());
        assertEquals("10:20:00", result.getChiefArriveTime());
        verify(emergencyLogRepository).save(emergencyLog);
    }

    @Test
    void deleteLogEntryRequiresEntryToBelongToEmergencyLog() {
        EmergencyLog emergencyLog = new EmergencyLog();
        LogI logEntry = new LogI();
        when(emergencyLogRepository.findById(7)).thenReturn(Optional.of(emergencyLog));
        when(logIRepository.findByIdAndEmergencyLog_Id(9, 7))
                .thenReturn(Optional.of(logEntry));

        emergencyService.deleteLogEntry(7, 9);

        verify(logIRepository).delete(logEntry);
    }

    @Test
    void deleteEmergencyLogRemovesTheParentAndItsCascadedRecords() {
        EmergencyLog emergencyLog = new EmergencyLog();
        when(emergencyLogRepository.findById(7)).thenReturn(Optional.of(emergencyLog));

        emergencyService.deleteEmergencyLog(7);

        verify(emergencyLogRepository).delete(emergencyLog);
    }

    @Test
    void deleteLogEntryRejectsAnEntryFromAnotherEmergencyLog() {
        when(emergencyLogRepository.findById(7)).thenReturn(Optional.of(new EmergencyLog()));
        when(logIRepository.findByIdAndEmergencyLog_Id(9, 7)).thenReturn(Optional.empty());

        assertThrows(IllegalArgumentException.class, () -> emergencyService.deleteLogEntry(7, 9));
    }
}
