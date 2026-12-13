package com.emermed.app.repository;

import com.emermed.app.entity.EmergencyLog;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface EmergencyLogRepository extends JpaRepository<EmergencyLog, Integer> {
    boolean existsByPatient_Id(Integer patientId);
    List<EmergencyLog> findByPatient_IdOrderByIdAsc(Integer patientId);
}
