package com.emermed.app.controller;

import com.emermed.app.dto.EmergencyLogSummary;
import com.emermed.app.entity.Patient;
import com.emermed.app.exception.ApiExceptionHandler;
import com.emermed.app.service.PatientService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.server.ResponseStatusException;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@ExtendWith(MockitoExtension.class)
class PatientControllerTest {

    @Mock
    private PatientService patientService;

    private MockMvc mockMvc;

    @BeforeEach
    void setUp() {
        mockMvc = MockMvcBuilders
                .standaloneSetup(new PatientController(patientService))
                .setControllerAdvice(new ApiExceptionHandler())
                .build();
    }

    @Test
    void updateUsesPathIdAndPatientFieldNames() throws Exception {
        when(patientService.update(eq(7), any(Patient.class))).thenAnswer(invocation -> {
            Patient patient = invocation.getArgument(1);
            patient.setId(7);
            return patient;
        });

        mockMvc.perform(put("/api/patients/7")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"name":"Patient 7","barcode":"P-7"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(7))
                .andExpect(jsonPath("$.name").value("Patient 7"))
                .andExpect(jsonPath("$.barcode").value("P-7"));

        verify(patientService).update(eq(7), any(Patient.class));
    }

    @Test
    void deleteReturnsNoContent() throws Exception {
        mockMvc.perform(delete("/api/patients/7"))
                .andExpect(status().isNoContent());

        verify(patientService).delete(7);
    }

    @Test
    void deleteWithHistoryReturnsConflictAndMessage() throws Exception {
        doThrow(new ResponseStatusException(
                HttpStatus.CONFLICT,
                "Cannot delete a patient with emergency records"
        )).when(patientService).delete(7);

        mockMvc.perform(delete("/api/patients/7"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.message").value(
                        "Cannot delete a patient with emergency records"
                ));
    }

    @Test
    void findEmergencyLogsReturnsPatientEpisodesInOrder() throws Exception {
        when(patientService.findEmergencyLogs(7)).thenReturn(java.util.List.of(
                new EmergencyLogSummary(10, "2026-01-01T10:00:00", null, null, 1),
                new EmergencyLogSummary(15, "2026-02-01T10:00:00", null, null, 1)
        ));

        mockMvc.perform(get("/api/patients/7/emergency-logs"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(10))
                .andExpect(jsonPath("$[0].startTime").value("2026-01-01T10:00:00"))
                .andExpect(jsonPath("$[1].id").value(15));

        verify(patientService).findEmergencyLogs(7);
    }
}
