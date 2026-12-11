package com.emermed.app.dto;

import java.util.Map;

public record DoctorCallRequest(
        Map<String, Entry> calls,
        Map<String, Entry> arrivals
) {
    public record Entry(String value, String time) {
    }
}
