package com.hrm.kpi_dss;

import com.hrm.kpi_dss.controller.NhanVienController;
import com.hrm.kpi_dss.repository.ChucVuRepository;
import com.hrm.kpi_dss.repository.NhanVienRepository;
import com.hrm.kpi_dss.repository.PhongBanRepository;
import com.hrm.kpi_dss.repository.VaiTroRepository;
import com.hrm.kpi_dss.service.NhanVienService;
import com.hrm.kpi_dss.service.PdfNhanVienService;
import org.junit.jupiter.api.Test;
import org.mockito.Mockito;
import org.springframework.http.HttpStatus;
import org.springframework.mock.web.MockMultipartFile;

import java.util.List;
import java.util.Map;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.when;

class PdfNhanVienServiceTest {

    @Test
    @SuppressWarnings("unchecked")
    void samplePdfRoundTripAndAdminGuard() throws Exception {
        NhanVienRepository nvRepo = Mockito.mock(NhanVienRepository.class);
        PhongBanRepository pbRepo = Mockito.mock(PhongBanRepository.class);
        ChucVuRepository cvRepo = Mockito.mock(ChucVuRepository.class);
        VaiTroRepository vtRepo = Mockito.mock(VaiTroRepository.class);
        when(nvRepo.findByTenDangNhap(anyString())).thenReturn(Optional.empty());
        when(nvRepo.findByEmail(anyString())).thenReturn(Optional.empty());

        PdfNhanVienService pdfService = new PdfNhanVienService(nvRepo, pbRepo, cvRepo, vtRepo);
        byte[] sampleBytes = pdfService.generateSampleEmployeePdf();
        assertNotNull(sampleBytes);
        assertTrue(sampleBytes.length > 1000, "Generated sample PDF should be non-empty");
        assertEquals("%PDF-", new String(sampleBytes, 0, 5));

        Map<String, Object> preview = pdfService.previewPdfEmployees(sampleBytes, "Mau_Ho_So_Nhan_Vien_HRM.pdf");
        assertEquals(Boolean.TRUE, preview.get("success"));
        assertEquals(3, preview.get("totalParsed"));

        List<Map<String, Object>> emps = (List<Map<String, Object>>) preview.get("employees");
        assertEquals("Nguyễn Minh Hoàng", emps.get(0).get("hoTen"));
        assertEquals("hoang.nguyen.pdf@company.com", emps.get(0).get("email"));
        assertEquals("Trần Ngọc Khánh Vy", emps.get(1).get("hoTen"));
        assertEquals("Nữ", emps.get(1).get("gioiTinh"));
        assertEquals("Lê Quốc Bảo", emps.get(2).get("hoTen"));

        // Verify RBAC: non-ADMIN cannot import PDF
        NhanVienService nvService = Mockito.mock(NhanVienService.class);
        NhanVienController controller = new NhanVienController(nvService, pdfService);
        MockMultipartFile mockFile = new MockMultipartFile("file", "test.pdf", "application/pdf", sampleBytes);
        var forbidden = controller.previewImportPdf("NHAN_VIEN", mockFile);
        assertEquals(HttpStatus.FORBIDDEN, forbidden.getStatusCode());

        var allowed = controller.previewImportPdf("ADMIN", mockFile);
        assertEquals(HttpStatus.OK, allowed.getStatusCode());
    }
}
