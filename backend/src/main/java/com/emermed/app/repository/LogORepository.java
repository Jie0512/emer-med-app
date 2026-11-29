package com.emermed.app.repository;

import com.emermed.app.entity.LogO;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

@Repository
public interface LogORepository extends JpaRepository<LogO, Integer> {
}
