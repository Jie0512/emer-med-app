package com.emermed.app.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.MapsId;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;
import com.fasterxml.jackson.annotation.JsonIgnore;

@Entity
@Table(name = "log_o")
public class LogO {

    @Id
    @Column(name = "emergency_log_id")
    private Integer emergencyLogId;

    @MapsId
    @OneToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "emergency_log_id")
    @JsonIgnore
    private EmergencyLog emergencyLog;

    @Column(length = 50)
    private String gcs;

    @Column(name = "pupil_size", length = 50)
    private String pupilSize;

    @Column(length = 50)
    private String breathe;

    @Column(name = "SPO2", length = 50)
    private String spo2;

    @Column(length = 50)
    private String heartbeat;

    @Column(name = "blood_pressure", length = 50)
    private String bloodPressure;

    @Column(name = "has_pulse")
    private Integer hasPulse;

    @Column(name = "heart_rate", length = 50)
    private String heartRate;

    public LogO() {
    }

    public Integer getEmergencyLogId() {
        return emergencyLogId;
    }

    public void setEmergencyLogId(Integer emergencyLogId) {
        this.emergencyLogId = emergencyLogId;
    }

    public EmergencyLog getEmergencyLog() {
        return emergencyLog;
    }

    public void setEmergencyLog(EmergencyLog emergencyLog) {
        this.emergencyLog = emergencyLog;
    }

    public String getGcs() {
        return gcs;
    }

    public void setGcs(String gcs) {
        this.gcs = gcs;
    }

    public String getPupilSize() {
        return pupilSize;
    }

    public void setPupilSize(String pupilSize) {
        this.pupilSize = pupilSize;
    }

    public String getBreathe() {
        return breathe;
    }

    public void setBreathe(String breathe) {
        this.breathe = breathe;
    }

    public String getSpo2() {
        return spo2;
    }

    public void setSpo2(String spo2) {
        this.spo2 = spo2;
    }

    public String getHeartbeat() {
        return heartbeat;
    }

    public void setHeartbeat(String heartbeat) {
        this.heartbeat = heartbeat;
    }

    public String getBloodPressure() {
        return bloodPressure;
    }

    public void setBloodPressure(String bloodPressure) {
        this.bloodPressure = bloodPressure;
    }

    public Integer getHasPulse() {
        return hasPulse;
    }

    public void setHasPulse(Integer hasPulse) {
        this.hasPulse = hasPulse;
    }

    public String getHeartRate() {
        return heartRate;
    }

    public void setHeartRate(String heartRate) {
        this.heartRate = heartRate;
    }
}
