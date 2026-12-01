package com.emermed.app.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import com.fasterxml.jackson.annotation.JsonIgnore;

@Entity
@Table(name = "log_i")
public class LogI {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Integer id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "emergency_log_id", nullable = false)
    @JsonIgnore
    private EmergencyLog emergencyLog;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "button_style_id")
    private ButtonStyle buttonStyle;

    @Column(name = "timestamp", length = 50)
    private String timestamp;

    private Double dosage;

    private Double levophed;

    private Double dopamin;

    private Double fentanyl;

    private Double dormicum;

    @Column(name = "log_template", columnDefinition = "text")
    private String logTemplate;

    public LogI() {
    }

    public Integer getId() {
        return id;
    }

    public void setId(Integer id) {
        this.id = id;
    }

    public EmergencyLog getEmergencyLog() {
        return emergencyLog;
    }

    public void setEmergencyLog(EmergencyLog emergencyLog) {
        this.emergencyLog = emergencyLog;
    }

    public ButtonStyle getButtonStyle() {
        return buttonStyle;
    }

    public void setButtonStyle(ButtonStyle buttonStyle) {
        this.buttonStyle = buttonStyle;
    }

    public String getTimestamp() {
        return timestamp;
    }

    public void setTimestamp(String timestamp) {
        this.timestamp = timestamp;
    }

    public Double getDosage() {
        return dosage;
    }

    public void setDosage(Double dosage) {
        this.dosage = dosage;
    }

    public Double getLevophed() {
        return levophed;
    }

    public void setLevophed(Double levophed) {
        this.levophed = levophed;
    }

    public Double getDopamin() {
        return dopamin;
    }

    public void setDopamin(Double dopamin) {
        this.dopamin = dopamin;
    }

    public Double getFentanyl() {
        return fentanyl;
    }

    public void setFentanyl(Double fentanyl) {
        this.fentanyl = fentanyl;
    }

    public Double getDormicum() {
        return dormicum;
    }

    public void setDormicum(Double dormicum) {
        this.dormicum = dormicum;
    }

    public String getLogTemplate() {
        return logTemplate;
    }

    public void setLogTemplate(String logTemplate) {
        this.logTemplate = logTemplate;
    }
}
