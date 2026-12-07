package com.emermed.app.entity;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class EmergencyLogSerializationTest {

    @Test
    void doesNotSerializeLazyPatientOrNurseAssociations() throws Exception {
        Patient patient = mock(Patient.class);
        when(patient.getId()).thenThrow(new IllegalStateException("Patient was loaded"));
        Nurse nurse = mock(Nurse.class);
        when(nurse.getId()).thenThrow(new IllegalStateException("Nurse was loaded"));

        EmergencyLog emergencyLog = new EmergencyLog();
        emergencyLog.setId(42);
        emergencyLog.setPatient(patient);
        emergencyLog.setNurse(nurse);

        String json = new ObjectMapper().writeValueAsString(emergencyLog);

        assertTrue(json.contains("\"id\":42"));
        assertFalse(json.contains("\"patient\""));
        assertFalse(json.contains("\"nurse\""));
    }
}
