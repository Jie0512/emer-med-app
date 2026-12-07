package com.emermed.app.controller;

import com.emermed.app.dto.NurseNameRequest;
import com.emermed.app.dto.NurseScanRequest;
import com.emermed.app.entity.Nurse;
import com.emermed.app.service.NurseService;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/nurses")
public class NurseController {
    private final NurseService nurseService;

    public NurseController(NurseService nurseService) {
        this.nurseService = nurseService;
    }

    @PostMapping("/scan")
    public Nurse registerBarcode(@RequestBody NurseScanRequest request) {
        return nurseService.registerBarcode(request == null ? null : request.barcode());
    }

    @PutMapping("/{id}")
    public Nurse updateName(
            @PathVariable Integer id,
            @RequestBody NurseNameRequest request
    ) {
        return nurseService.updateName(id, request == null ? null : request.name());
    }
}
