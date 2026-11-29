package com.emermed.app.dto;

public record EndEmergencyRequest(
        String endTime,
        String outcome,
        Integer isStop
) {
}
