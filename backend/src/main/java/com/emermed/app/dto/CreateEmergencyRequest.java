package com.emermed.app.dto;

public record CreateEmergencyRequest(
        Integer patientId,
        Integer nurseId,
        String startTime
) {
}
