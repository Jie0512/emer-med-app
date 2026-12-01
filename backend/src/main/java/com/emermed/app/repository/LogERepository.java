package com.emermed.app.repository;

import com.emermed.app.entity.LogE;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

@Repository
public interface LogERepository extends JpaRepository<LogE, Integer> {
}
