package com.emermed.app.repository;

import com.emermed.app.entity.EmergencyLog;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

@Repository
public interface EmergencyLogRepository extends JpaRepository<EmergencyLog, Integer> {
    boolean existsByPatient_Id(Integer patientId);
}
