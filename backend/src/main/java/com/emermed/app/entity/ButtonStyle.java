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
@Table(name = "button_style")
public class ButtonStyle {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Integer id;

    private Integer category;

    @Column(length = 255)
    private String label;

    @Column(name = "bg_color")
    private Integer bgColor;

    @Column(name = "text_color")
    private Integer textColor;

    @Column(name = "need_timer")
    private Integer needTimer;

    @Column(name = "timer_sec")
    private Integer timerSec;

    @Column(name = "drug_name", length = 255)
    private String drugName;

    @Column(length = 50)
    private String unit;

    @Column(name = "log_template", columnDefinition = "text")
    private String logTemplate;

    private Integer priority;

    @Column(name = "requires_time")
    private Integer requiresTime;

    @OneToMany(mappedBy = "buttonStyle")
    @JsonIgnore
    private List<LogI> logEntries = new ArrayList<>();

    public ButtonStyle() {
    }

    public Integer getId() {
        return id;
    }

    public void setId(Integer id) {
        this.id = id;
    }

    public Integer getCategory() {
        return category;
    }

    public void setCategory(Integer category) {
        this.category = category;
    }

    public String getLabel() {
        return label;
    }

    public void setLabel(String label) {
        this.label = label;
    }

    public Integer getBgColor() {
        return bgColor;
    }

    public void setBgColor(Integer bgColor) {
        this.bgColor = bgColor;
    }

    public Integer getTextColor() {
        return textColor;
    }

    public void setTextColor(Integer textColor) {
        this.textColor = textColor;
    }

    public Integer getNeedTimer() {
        return needTimer;
    }

    public void setNeedTimer(Integer needTimer) {
        this.needTimer = needTimer;
    }

    public Integer getTimerSec() {
        return timerSec;
    }

    public void setTimerSec(Integer timerSec) {
        this.timerSec = timerSec;
    }

    public String getDrugName() {
        return drugName;
    }

    public void setDrugName(String drugName) {
        this.drugName = drugName;
    }

    public String getUnit() {
        return unit;
    }

    public void setUnit(String unit) {
        this.unit = unit;
    }

    public String getLogTemplate() {
        return logTemplate;
    }

    public void setLogTemplate(String logTemplate) {
        this.logTemplate = logTemplate;
    }

    public Integer getPriority() {
        return priority;
    }

    public void setPriority(Integer priority) {
        this.priority = priority;
    }

    public Integer getRequiresTime() {
        return requiresTime;
    }

    public void setRequiresTime(Integer requiresTime) {
        this.requiresTime = requiresTime;
    }

    public List<LogI> getLogEntries() {
        return logEntries;
    }
}
