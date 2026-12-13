package com.emermed.app.controller;

import com.emermed.app.dto.CompleteEmergencyRecord;
import com.emermed.app.dto.CreateEmergencyRequest;
import com.emermed.app.dto.DoctorCallRequest;
import com.emermed.app.dto.EndEmergencyRequest;
import com.emermed.app.dto.LogIRequest;
import com.emermed.app.entity.EmergencyLog;
import com.emermed.app.entity.LogE;
import com.emermed.app.entity.LogI;
import com.emermed.app.entity.LogO;
import com.emermed.app.service.EmergencyService;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/emergency-logs")
public class EmergencyController {
    private final EmergencyService emergencyService;

    public EmergencyController(EmergencyService emergencyService) {
        this.emergencyService = emergencyService;
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public EmergencyLog createEmergencyLog(@RequestBody CreateEmergencyRequest request) {
        return emergencyService.createEmergencyLog(
                request.patientId(),
                request.nurseId(),
                request.startTime()
        );
    }

    @PutMapping("/{emergencyLogId}/initial-assessment")
    public LogO updateInitialAssessment(
            @PathVariable Integer emergencyLogId,
            @RequestBody LogO assessment
    ) {
        return emergencyService.upsertInitialAssessment(emergencyLogId, assessment);
    }

    @PostMapping("/{emergencyLogId}/log-i")
    @ResponseStatus(HttpStatus.CREATED)
    public LogI addLogEntry(
            @PathVariable Integer emergencyLogId,
            @RequestBody LogIRequest request
    ) {
        return emergencyService.addLogEntry(
                emergencyLogId,
                request.buttonStyleId(),
                request.timestamp(),
                request.dosage(),
                request.levophed(),
                request.dopamin(),
                request.fentanyl(),
                request.dormicum(),
                request.logTemplate()
        );
    }

    @GetMapping("/{emergencyLogId}/log-i")
    public List<LogI> findLogEntries(@PathVariable Integer emergencyLogId) {
        return emergencyService.findLogEntries(emergencyLogId);
    }

    @DeleteMapping("/{emergencyLogId}/log-i/{logEntryId}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void deleteLogEntry(
            @PathVariable Integer emergencyLogId,
            @PathVariable Integer logEntryId
    ) {
        emergencyService.deleteLogEntry(emergencyLogId, logEntryId);
    }

    @DeleteMapping("/{emergencyLogId}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void deleteEmergencyLog(@PathVariable Integer emergencyLogId) {
        emergencyService.deleteEmergencyLog(emergencyLogId);
    }

    @PutMapping("/{emergencyLogId}/end")
    public EmergencyLog endEmergency(
            @PathVariable Integer emergencyLogId,
            @RequestBody EndEmergencyRequest request
    ) {
        return emergencyService.endEmergency(
                emergencyLogId,
                request.endTime(),
                request.outcome(),
                request.isStop()
        );
    }

    @PutMapping("/{emergencyLogId}/doctor-calls")
    public EmergencyLog updateDoctorCalls(
            @PathVariable Integer emergencyLogId,
            @RequestBody DoctorCallRequest request
    ) {
        return emergencyService.updateDoctorCalls(emergencyLogId, request);
    }

    @PutMapping("/{emergencyLogId}/outcome-assessment")
    public LogE updateOutcomeAssessment(
            @PathVariable Integer emergencyLogId,
            @RequestBody LogE assessment
    ) {
        return emergencyService.upsertOutcomeAssessment(emergencyLogId, assessment);
    }

    @GetMapping("/{emergencyLogId}/complete")
    public CompleteEmergencyRecord findCompleteRecord(@PathVariable Integer emergencyLogId) {
        return emergencyService.getCompleteRecord(emergencyLogId);
    }
}
