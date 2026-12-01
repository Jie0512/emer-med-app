package com.emermed.app.dto;

import com.emermed.app.entity.EmergencyLog;
import com.emermed.app.entity.LogE;
import com.emermed.app.entity.LogI;
import com.emermed.app.entity.LogO;

import java.util.List;

public record CompleteEmergencyRecord(
        EmergencyLog emergencyLog,
        LogO initialAssessment,
        List<LogI> interventions,
        LogE outcomeAssessment
) {
}
