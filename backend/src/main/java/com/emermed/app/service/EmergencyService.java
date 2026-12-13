package com.emermed.app.service;

import com.emermed.app.dto.CompleteEmergencyRecord;
import com.emermed.app.dto.DoctorCallRequest;
import com.emermed.app.entity.ButtonStyle;
import com.emermed.app.entity.EmergencyLog;
import com.emermed.app.entity.LogE;
import com.emermed.app.entity.LogI;
import com.emermed.app.entity.LogO;
import com.emermed.app.entity.Nurse;
import com.emermed.app.entity.Patient;
import com.emermed.app.repository.ButtonStyleRepository;
import com.emermed.app.repository.EmergencyLogRepository;
import com.emermed.app.repository.LogERepository;
import com.emermed.app.repository.LogIRepository;
import com.emermed.app.repository.LogORepository;
import com.emermed.app.repository.NurseRepository;
import com.emermed.app.repository.PatientRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Map;

@Service
public class EmergencyService {
    private final EmergencyLogRepository emergencyLogRepository;
    private final PatientRepository patientRepository;
    private final NurseRepository nurseRepository;
    private final ButtonStyleRepository buttonStyleRepository;
    private final LogIRepository logIRepository;
    private final LogORepository logORepository;
    private final LogERepository logERepository;

    public EmergencyService(
            EmergencyLogRepository emergencyLogRepository,
            PatientRepository patientRepository,
            NurseRepository nurseRepository,
            ButtonStyleRepository buttonStyleRepository,
            LogIRepository logIRepository,
            LogORepository logORepository,
            LogERepository logERepository
    ) {
        this.emergencyLogRepository = emergencyLogRepository;
        this.patientRepository = patientRepository;
        this.nurseRepository = nurseRepository;
        this.buttonStyleRepository = buttonStyleRepository;
        this.logIRepository = logIRepository;
        this.logORepository = logORepository;
        this.logERepository = logERepository;
    }

    @Transactional
    public EmergencyLog createEmergencyLog(Integer patientId, Integer nurseId, String startTime) {
        Patient patient = patientRepository.findById(patientId)
                .orElseThrow(() -> new IllegalArgumentException("Patient not found: " + patientId));

        EmergencyLog emergencyLog = new EmergencyLog();
        emergencyLog.setPatient(patient);
        emergencyLog.setStartTime(startTime);
        emergencyLog.setIsStop(0);

        if (nurseId != null) {
            Nurse nurse = nurseRepository.findById(nurseId)
                    .orElseThrow(() -> new IllegalArgumentException("Nurse not found: " + nurseId));
            emergencyLog.setNurse(nurse);
        }

        return emergencyLogRepository.save(emergencyLog);
    }

    @Transactional
    public LogO upsertInitialAssessment(Integer emergencyLogId, LogO assessment) {
        EmergencyLog emergencyLog = requireEmergencyLog(emergencyLogId);
        LogO persisted = logORepository.findById(emergencyLogId).orElse(new LogO());
        copyInitialAssessment(persisted, assessment);
        persisted.setEmergencyLog(emergencyLog);
        emergencyLog.setInitialAssessment(persisted);
        return logORepository.save(persisted);
    }

    @Transactional
    public LogI addLogEntry(
            Integer emergencyLogId,
            Integer buttonStyleId,
            String timestamp,
            Double dosage,
            Double levophed,
            Double dopamin,
            Double fentanyl,
            Double dormicum,
            String logTemplate
    ) {
        EmergencyLog emergencyLog = requireEmergencyLog(emergencyLogId);
        LogI logEntry = new LogI();
        logEntry.setEmergencyLog(emergencyLog);
        logEntry.setTimestamp(timestamp);
        logEntry.setDosage(dosage);
        logEntry.setLevophed(levophed);
        logEntry.setDopamin(dopamin);
        logEntry.setFentanyl(fentanyl);
        logEntry.setDormicum(dormicum);
        logEntry.setLogTemplate(logTemplate);

        if (buttonStyleId != null) {
            ButtonStyle buttonStyle = buttonStyleRepository.findById(buttonStyleId)
                    .orElseThrow(() -> new IllegalArgumentException("ButtonStyle not found: " + buttonStyleId));
            logEntry.setButtonStyle(buttonStyle);
        }

        emergencyLog.addLogEntry(logEntry);
        return logIRepository.save(logEntry);
    }

    @Transactional(readOnly = true)
    public List<LogI> findLogEntries(Integer emergencyLogId) {
        requireEmergencyLog(emergencyLogId);
        return logIRepository.findByEmergencyLog_Id(emergencyLogId);
    }

    @Transactional
    public void deleteLogEntry(Integer emergencyLogId, Integer logEntryId) {
        requireEmergencyLog(emergencyLogId);
        LogI logEntry = logIRepository.findByIdAndEmergencyLog_Id(
                        logEntryId,
                        emergencyLogId
                )
                .orElseThrow(() -> new IllegalArgumentException(
                        "Log entry not found: " + logEntryId
                ));
        logIRepository.delete(logEntry);
    }

    @Transactional
    public void deleteEmergencyLog(Integer emergencyLogId) {
        emergencyLogRepository.delete(requireEmergencyLog(emergencyLogId));
    }

    @Transactional
    public EmergencyLog endEmergency(
            Integer emergencyLogId,
            String endTime,
            String outcome,
            Integer isStop
    ) {
        EmergencyLog emergencyLog = requireEmergencyLog(emergencyLogId);
        emergencyLog.setEndTime(endTime);
        emergencyLog.setOutcome(outcome);
        emergencyLog.setIsStop(isStop == null ? 1 : isStop);
        return emergencyLogRepository.save(emergencyLog);
    }

    @Transactional
    public EmergencyLog updateDoctorCalls(
            Integer emergencyLogId,
            DoctorCallRequest request
    ) {
        EmergencyLog emergencyLog = requireEmergencyLog(emergencyLogId);
        updateDoctorEntries(emergencyLog, request.calls(), false);
        updateDoctorEntries(emergencyLog, request.arrivals(), true);
        return emergencyLogRepository.save(emergencyLog);
    }

    @Transactional
    public LogE upsertOutcomeAssessment(Integer emergencyLogId, LogE assessment) {
        EmergencyLog emergencyLog = requireEmergencyLog(emergencyLogId);
        LogE persisted = logERepository.findById(emergencyLogId).orElse(new LogE());
        copyOutcomeAssessment(persisted, assessment);
        persisted.setEmergencyLog(emergencyLog);
        emergencyLog.setOutcomeAssessment(persisted);
        return logERepository.save(persisted);
    }

    @Transactional(readOnly = true)
    public CompleteEmergencyRecord getCompleteRecord(Integer emergencyLogId) {
        EmergencyLog emergencyLog = requireEmergencyLog(emergencyLogId);
        LogO initial = logORepository.findById(emergencyLogId).orElse(null);
        List<LogI> interventions = logIRepository.findByEmergencyLog_Id(emergencyLogId);
        LogE outcome = logERepository.findById(emergencyLogId).orElse(null);
        return new CompleteEmergencyRecord(emergencyLog, initial, interventions, outcome);
    }

    private EmergencyLog requireEmergencyLog(Integer emergencyLogId) {
        if (emergencyLogId == null) {
            throw new IllegalArgumentException("EmergencyLog id is required");
        }
        return emergencyLogRepository.findById(emergencyLogId)
                .orElseThrow(() -> new IllegalArgumentException("EmergencyLog not found: " + emergencyLogId));
    }

    private void updateDoctorEntries(
            EmergencyLog emergencyLog,
            Map<String, DoctorCallRequest.Entry> entries,
            boolean arrival
    ) {
        if (entries == null) {
            return;
        }

        entries.forEach((role, entry) -> {
            if (entry == null) {
                throw new IllegalArgumentException("Doctor call entry is required: " + role);
            }
            switch (role) {
                case "resident" -> {
                    if (arrival) {
                        emergencyLog.setResidentArrive(entry.value());
                        emergencyLog.setResidentArriveTime(entry.time());
                    } else {
                        emergencyLog.setResidentCall(entry.value());
                        emergencyLog.setResidentCallTime(entry.time());
                    }
                }
                case "chief" -> {
                    if (arrival) {
                        emergencyLog.setChiefArrive(entry.value());
                        emergencyLog.setChiefArriveTime(entry.time());
                    } else {
                        emergencyLog.setChiefCall(entry.value());
                        emergencyLog.setChiefCallTime(entry.time());
                    }
                }
                case "attending" -> {
                    if (arrival) {
                        emergencyLog.setAttendingArrive(entry.value());
                        emergencyLog.setAttendingArriveTime(entry.time());
                    } else {
                        emergencyLog.setAttendingCall(entry.value());
                        emergencyLog.setAttendingCallTime(entry.time());
                    }
                }
                case "anesthesiologist" -> {
                    if (arrival) {
                        emergencyLog.setAnesthesiologistArrive(entry.value());
                        emergencyLog.setAnesthesiologistArriveTime(entry.time());
                    } else {
                        emergencyLog.setAnesthesiologistCall(entry.value());
                        emergencyLog.setAnesthesiologistCallTime(entry.time());
                    }
                }
                case "emergencyTeam" -> {
                    if (arrival) {
                        emergencyLog.setEmergencyTeamArrive(entry.value());
                        emergencyLog.setEmergencyTeamArriveTime(entry.time());
                    } else {
                        emergencyLog.setEmergencyTeamCall(entry.value());
                        emergencyLog.setEmergencyTeamCallTime(entry.time());
                    }
                }
                case "other" -> {
                    if (arrival) {
                        emergencyLog.setOtherArrive(entry.value());
                        emergencyLog.setOtherArriveTime(entry.time());
                    } else {
                        emergencyLog.setOtherCall(entry.value());
                        emergencyLog.setOtherCallTime(entry.time());
                    }
                }
                default -> throw new IllegalArgumentException("Unsupported doctor role: " + role);
            }
        });
    }

    private void copyInitialAssessment(LogO target, LogO source) {
        target.setGcs(source.getGcs());
        target.setPupilSize(source.getPupilSize());
        target.setBreathe(source.getBreathe());
        target.setSpo2(source.getSpo2());
        target.setHeartbeat(source.getHeartbeat());
        target.setBloodPressure(source.getBloodPressure());
        target.setHasPulse(source.getHasPulse());
        target.setHeartRate(source.getHeartRate());
    }

    private void copyOutcomeAssessment(LogE target, LogE source) {
        target.setHasPulse(source.getHasPulse());
        target.setBreathe(source.getBreathe());
        target.setSpo2(source.getSpo2());
        target.setHeartRate(source.getHeartRate());
        target.setHeartbeat(source.getHeartbeat());
        target.setBloodPressure(source.getBloodPressure());
        target.setDestination(source.getDestination());
    }
}
