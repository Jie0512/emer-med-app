package com.emermed.app.repository;

import com.emermed.app.entity.LogI;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface LogIRepository extends JpaRepository<LogI, Integer> {
    List<LogI> findByEmergencyLog_Id(Integer emergencyLogId);
}
