package com.emermed.app.controller;

import com.emermed.app.entity.Nurse;
import com.emermed.app.exception.ApiExceptionHandler;
import com.emermed.app.service.NurseService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.hamcrest.Matchers.nullValue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@ExtendWith(MockitoExtension.class)
class NurseControllerTest {

    @Mock
    private NurseService nurseService;

    private MockMvc mockMvc;

    @BeforeEach
    void setUp() {
        mockMvc = MockMvcBuilders
                .standaloneSetup(new NurseController(nurseService))
                .setControllerAdvice(new ApiExceptionHandler())
                .build();
    }

    @Test
    void scanRegistersAndReturnsNurseBarcode() throws Exception {
        Nurse nurse = nurse(4, null, "N-4");
        when(nurseService.registerBarcode("N-4")).thenReturn(nurse);

        mockMvc.perform(post("/api/nurses/scan")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"barcode":"N-4"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(4))
                .andExpect(jsonPath("$.name").value(nullValue()))
                .andExpect(jsonPath("$.barcode").value("N-4"));

        verify(nurseService).registerBarcode("N-4");
    }

    @Test
    void updateChangesNurseName() throws Exception {
        Nurse nurse = nurse(4, "Nurse Four", "N-4");
        when(nurseService.updateName(4, "Nurse Four")).thenReturn(nurse);

        mockMvc.perform(put("/api/nurses/4")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"name":"Nurse Four"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.name").value("Nurse Four"))
                .andExpect(jsonPath("$.barcode").value("N-4"));

        verify(nurseService).updateName(4, "Nurse Four");
    }

    private Nurse nurse(Integer id, String name, String barcode) {
        Nurse nurse = new Nurse();
        nurse.setId(id);
        nurse.setName(name);
        nurse.setBarcode(barcode);
        return nurse;
    }
}
