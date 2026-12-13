package com.emermed.app.dto;

public record EmergencyLogSummary(
        Integer id,
        String startTime,
        String endTime,
        String outcome,
        Integer isStop
) {
}
