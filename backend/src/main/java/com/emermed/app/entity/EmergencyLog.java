package com.emermed.app.entity;

import java.util.ArrayList;
import java.util.List;

import jakarta.persistence.CascadeType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.OneToMany;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;
import com.fasterxml.jackson.annotation.JsonIgnore;

@Entity
@Table(name = "emergency_logs")
public class EmergencyLog {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Integer id;

    @JsonIgnore
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "patient_id", nullable = false)
    private Patient patient;

    @JsonIgnore
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "nurse_id")
    private Nurse nurse;

    @OneToMany(
            mappedBy = "emergencyLog",
            cascade = CascadeType.ALL,
            orphanRemoval = true
    )
    @JsonIgnore
    private List<LogI> logEntries = new ArrayList<>();

    @OneToOne(
            mappedBy = "emergencyLog",
            cascade = CascadeType.ALL,
            orphanRemoval = true
    )
    @JsonIgnore
    private LogO initialAssessment;

    @OneToOne(
            mappedBy = "emergencyLog",
            cascade = CascadeType.ALL,
            orphanRemoval = true
    )
    @JsonIgnore
    private LogE outcomeAssessment;

    @Column(name = "start_time", length = 50)
    private String startTime;

    @Column(name = "end_time", length = 50)
    private String endTime;

    @Column(length = 255)
    private String outcome;

    @Column(name = "isStop")
    private Integer isStop;

    @Column(name = "residentCall", length = 50)
    private String residentCall;

    @Column(name = "residentCallTime", length = 50)
    private String residentCallTime;

    @Column(name = "chiefCall", length = 50)
    private String chiefCall;

    @Column(name = "chiefCallTime", length = 50)
    private String chiefCallTime;

    @Column(name = "attendingCall", length = 50)
    private String attendingCall;

    @Column(name = "attendingCallTime", length = 50)
    private String attendingCallTime;

    @Column(name = "anesthesiologistCall", length = 50)
    private String anesthesiologistCall;

    @Column(name = "anesthesiologistCallTime", length = 50)
    private String anesthesiologistCallTime;

    @Column(name = "emergencyTeamCall", length = 50)
    private String emergencyTeamCall;

    @Column(name = "emergencyTeamCallTime", length = 50)
    private String emergencyTeamCallTime;

    @Column(name = "otherCall", length = 50)
    private String otherCall;

    @Column(name = "otherCallTime", length = 50)
    private String otherCallTime;

    @Column(name = "residentArrive", length = 50)
    private String residentArrive;

    @Column(name = "residentArriveTime", length = 50)
    private String residentArriveTime;

    @Column(name = "chiefArrive", length = 50)
    private String chiefArrive;

    @Column(name = "chiefArriveTime", length = 50)
    private String chiefArriveTime;

    @Column(name = "attendingArrive", length = 50)
    private String attendingArrive;

    @Column(name = "attendingArriveTime", length = 50)
    private String attendingArriveTime;

    @Column(name = "anesthesiologistArrive", length = 50)
    private String anesthesiologistArrive;

    @Column(name = "anesthesiologistArriveTime", length = 50)
    private String anesthesiologistArriveTime;

    @Column(name = "emergencyTeamArrive", length = 50)
    private String emergencyTeamArrive;

    @Column(name = "emergencyTeamArriveTime", length = 50)
    private String emergencyTeamArriveTime;

    @Column(name = "otherArrive", length = 50)
    private String otherArrive;

    @Column(name = "otherArriveTime", length = 50)
    private String otherArriveTime;

    public EmergencyLog() {
    }

    public Integer getId() {
        return id;
    }

    public void setId(Integer id) {
        this.id = id;
    }

    public Patient getPatient() {
        return patient;
    }

    public void setPatient(Patient patient) {
        this.patient = patient;
    }

    public Nurse getNurse() {
        return nurse;
    }

    public void setNurse(Nurse nurse) {
        this.nurse = nurse;
    }

    public List<LogI> getLogEntries() {
        return logEntries;
    }

    public void addLogEntry(LogI logEntry) {
        if (!logEntries.contains(logEntry)) {
            logEntries.add(logEntry);
            logEntry.setEmergencyLog(this);
        }
    }

    public void removeLogEntry(LogI logEntry) {
        if (logEntries.remove(logEntry)) {
            logEntry.setEmergencyLog(null);
        }
    }

    public LogO getInitialAssessment() {
        return initialAssessment;
    }

    public void setInitialAssessment(LogO initialAssessment) {
        if (this.initialAssessment != null && this.initialAssessment != initialAssessment) {
            this.initialAssessment.setEmergencyLog(null);
        }
        this.initialAssessment = initialAssessment;
        if (initialAssessment != null) {
            initialAssessment.setEmergencyLog(this);
        }
    }

    public LogE getOutcomeAssessment() {
        return outcomeAssessment;
    }

    public void setOutcomeAssessment(LogE outcomeAssessment) {
        if (this.outcomeAssessment != null && this.outcomeAssessment != outcomeAssessment) {
            this.outcomeAssessment.setEmergencyLog(null);
        }
        this.outcomeAssessment = outcomeAssessment;
        if (outcomeAssessment != null) {
            outcomeAssessment.setEmergencyLog(this);
        }
    }

    public String getStartTime() {
        return startTime;
    }

    public void setStartTime(String startTime) {
        this.startTime = startTime;
    }

    public String getEndTime() {
        return endTime;
    }

    public void setEndTime(String endTime) {
        this.endTime = endTime;
    }

    public String getOutcome() {
        return outcome;
    }

    public void setOutcome(String outcome) {
        this.outcome = outcome;
    }

    public Integer getIsStop() {
        return isStop;
    }

    public void setIsStop(Integer isStop) {
        this.isStop = isStop;
    }

    public String getResidentCall() {
        return residentCall;
    }

    public void setResidentCall(String residentCall) {
        this.residentCall = residentCall;
    }

    public String getResidentCallTime() {
        return residentCallTime;
    }

    public void setResidentCallTime(String residentCallTime) {
        this.residentCallTime = residentCallTime;
    }

    public String getChiefCall() {
        return chiefCall;
    }

    public void setChiefCall(String chiefCall) {
        this.chiefCall = chiefCall;
    }

    public String getChiefCallTime() {
        return chiefCallTime;
    }

    public void setChiefCallTime(String chiefCallTime) {
        this.chiefCallTime = chiefCallTime;
    }

    public String getAttendingCall() {
        return attendingCall;
    }

    public void setAttendingCall(String attendingCall) {
        this.attendingCall = attendingCall;
    }

    public String getAttendingCallTime() {
        return attendingCallTime;
    }

    public void setAttendingCallTime(String attendingCallTime) {
        this.attendingCallTime = attendingCallTime;
    }

    public String getAnesthesiologistCall() {
        return anesthesiologistCall;
    }

    public void setAnesthesiologistCall(String anesthesiologistCall) {
        this.anesthesiologistCall = anesthesiologistCall;
    }

    public String getAnesthesiologistCallTime() {
        return anesthesiologistCallTime;
    }

    public void setAnesthesiologistCallTime(String anesthesiologistCallTime) {
        this.anesthesiologistCallTime = anesthesiologistCallTime;
    }

    public String getEmergencyTeamCall() {
        return emergencyTeamCall;
    }

    public void setEmergencyTeamCall(String emergencyTeamCall) {
        this.emergencyTeamCall = emergencyTeamCall;
    }

    public String getEmergencyTeamCallTime() {
        return emergencyTeamCallTime;
    }

    public void setEmergencyTeamCallTime(String emergencyTeamCallTime) {
        this.emergencyTeamCallTime = emergencyTeamCallTime;
    }

    public String getOtherCall() {
        return otherCall;
    }

    public void setOtherCall(String otherCall) {
        this.otherCall = otherCall;
    }

    public String getOtherCallTime() {
        return otherCallTime;
    }

    public void setOtherCallTime(String otherCallTime) {
        this.otherCallTime = otherCallTime;
    }

    public String getResidentArrive() {
        return residentArrive;
    }

    public void setResidentArrive(String residentArrive) {
        this.residentArrive = residentArrive;
    }

    public String getResidentArriveTime() {
        return residentArriveTime;
    }

    public void setResidentArriveTime(String residentArriveTime) {
        this.residentArriveTime = residentArriveTime;
    }

    public String getChiefArrive() {
        return chiefArrive;
    }

    public void setChiefArrive(String chiefArrive) {
        this.chiefArrive = chiefArrive;
    }

    public String getChiefArriveTime() {
        return chiefArriveTime;
    }

    public void setChiefArriveTime(String chiefArriveTime) {
        this.chiefArriveTime = chiefArriveTime;
    }

    public String getAttendingArrive() {
        return attendingArrive;
    }

    public void setAttendingArrive(String attendingArrive) {
        this.attendingArrive = attendingArrive;
    }

    public String getAttendingArriveTime() {
        return attendingArriveTime;
    }

    public void setAttendingArriveTime(String attendingArriveTime) {
        this.attendingArriveTime = attendingArriveTime;
    }

    public String getAnesthesiologistArrive() {
        return anesthesiologistArrive;
    }

    public void setAnesthesiologistArrive(String anesthesiologistArrive) {
        this.anesthesiologistArrive = anesthesiologistArrive;
    }

    public String getAnesthesiologistArriveTime() {
        return anesthesiologistArriveTime;
    }

    public void setAnesthesiologistArriveTime(String anesthesiologistArriveTime) {
        this.anesthesiologistArriveTime = anesthesiologistArriveTime;
    }

    public String getEmergencyTeamArrive() {
        return emergencyTeamArrive;
    }

    public void setEmergencyTeamArrive(String emergencyTeamArrive) {
        this.emergencyTeamArrive = emergencyTeamArrive;
    }

    public String getEmergencyTeamArriveTime() {
        return emergencyTeamArriveTime;
    }

    public void setEmergencyTeamArriveTime(String emergencyTeamArriveTime) {
        this.emergencyTeamArriveTime = emergencyTeamArriveTime;
    }

    public String getOtherArrive() {
        return otherArrive;
    }

    public void setOtherArrive(String otherArrive) {
        this.otherArrive = otherArrive;
    }

    public String getOtherArriveTime() {
        return otherArriveTime;
    }

    public void setOtherArriveTime(String otherArriveTime) {
        this.otherArriveTime = otherArriveTime;
    }
}
