package com.emermed.app.dto;

public record LogIRequest(
        Integer buttonStyleId,
        String timestamp,
        Double dosage,
        Double levophed,
        Double dopamin,
        Double fentanyl,
        Double dormicum,
        String logTemplate
) {
}
