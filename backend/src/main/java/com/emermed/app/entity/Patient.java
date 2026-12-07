package com.emermed.app.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.OneToMany;
import jakarta.persistence.Table;
import java.util.ArrayList;
import java.util.List;
import com.fasterxml.jackson.annotation.JsonIgnore;

@Entity
@Table(name = "patient")
public class Patient {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id")
    private Integer id;

    @Column(name = "name", length = 255)
    private String name;

    @Column(name = "barcode", nullable = false, unique = true, length = 255)
    private String barcode;

    @OneToMany(mappedBy = "patient")
    @JsonIgnore
    private List<EmergencyLog> emergencyLogs = new ArrayList<>();

    public Patient() {
    }

    public Integer getId() {
        return id;
    }

    public void setId(Integer id) {
        this.id = id;
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name;
    }

    public String getBarcode() {
        return barcode;
    }

    public void setBarcode(String barcode) {
        this.barcode = barcode;
    }

    public List<EmergencyLog> getEmergencyLogs() {
        return emergencyLogs;
    }

    public void addEmergencyLog(EmergencyLog emergencyLog) {
        if (!emergencyLogs.contains(emergencyLog)) {
            emergencyLogs.add(emergencyLog);
            emergencyLog.setPatient(this);
        }
    }

    public void removeEmergencyLog(EmergencyLog emergencyLog) {
        if (emergencyLogs.remove(emergencyLog)) {
            emergencyLog.setPatient(null);
        }
    }
}
