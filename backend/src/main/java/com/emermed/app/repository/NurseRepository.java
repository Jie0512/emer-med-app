package com.emermed.app.repository;

import com.emermed.app.entity.Nurse;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;

@Repository
public interface NurseRepository extends JpaRepository<Nurse, Integer> {
    Optional<Nurse> findByBarcode(String barcode);
}
