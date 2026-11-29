package com.emermed.app.repository;

import com.emermed.app.entity.ButtonStyle;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

@Repository
public interface ButtonStyleRepository extends JpaRepository<ButtonStyle, Integer> {
}
