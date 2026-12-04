package com.hrm.kpi_dss.controller;

import com.hrm.kpi_dss.entity.NhanVien;
import com.hrm.kpi_dss.service.NhanVienService;
import com.hrm.kpi_dss.service.PdfNhanVienService;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/nhan-vien")
@CrossOrigin(origins = "*") // Mở CORS để sau này React Native/Web có thể gọi API
public class NhanVienController {

    private final NhanVienService nhanVienService;
    private final PdfNhanVienService pdfNhanVienService;

    public NhanVienController(NhanVienService nhanVienService, PdfNhanVienService pdfNhanVienService) {
        this.nhanVienService = nhanVienService;
        this.pdfNhanVienService = pdfNhanVienService;
    }

    // API lấy toàn bộ danh sách nhân viên
    @GetMapping("/danh-sach")
    public ResponseEntity<List<NhanVien>> getAllNhanVien() {
        List<NhanVien> danhSach = nhanVienService.layDanhSachNhanVien();
        return ResponseEntity.ok(danhSach);
    }

    // API lấy thông tin 1 nhân viên theo ID
    @GetMapping("/{id}")
    public ResponseEntity<NhanVien> getNhanVienById(@PathVariable Integer id) {
        return nhanVienService.layThongTinNhanVien(id)
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }

    // Tải file PDF mẫu chứa hồ sơ nhân viên chuẩn (dùng để test hoặc đối chiếu)
    @GetMapping("/import-pdf/sample")
    public ResponseEntity<byte[]> downloadSamplePdf() {
        try {
            byte[] pdfBytes = pdfNhanVienService.generateSampleEmployeePdf();
            return ResponseEntity.ok()
                    .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=\"Mau_Ho_So_Nhan_Vien_HRM.pdf\"")
                    .contentType(MediaType.APPLICATION_PDF)
                    .body(pdfBytes);
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR).build();
        }
    }

    // Phân tích PDF hồ sơ nhân viên (Chỉ ADMIN) -> trả về dữ liệu Preview
    @PostMapping(value = "/import-pdf/preview", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<Map<String, Object>> previewImportPdf(
            @RequestHeader(value = "X-User-Role", required = false) String role,
            @RequestParam("file") MultipartFile file) {
        if (!"ADMIN".equalsIgnoreCase(role != null ? role.trim() : "")) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of(
                    "success", false,
                    "message", "Chỉ Quản Trị Viên (ADMIN) mới có quyền nhập hồ sơ nhân viên từ PDF!"
            ));
        }
        if (file == null || file.isEmpty()) {
            return ResponseEntity.badRequest().body(Map.of(
                    "success", false,
                    "message", "Vui lòng chọn file PDF hợp lệ!"
            ));
        }
        try {
            return ResponseEntity.ok(pdfNhanVienService.previewPdfEmployees(file.getBytes(), file.getOriginalFilename()));
        } catch (Exception e) {
            return ResponseEntity.badRequest().body(Map.of(
                    "success", false,
                    "message", "Không thể đọc file PDF: " + e.getMessage()
            ));
        }
    }

    // Lưu chính thức các hồ sơ đã kiểm duyệt vào SQL Server (Chỉ ADMIN)
    @PostMapping("/import-pdf/confirm")
    public ResponseEntity<Map<String, Object>> confirmImportPdf(
            @RequestHeader(value = "X-User-Role", required = false) String role,
            @RequestBody List<Map<String, Object>> employees) {
        if (!"ADMIN".equalsIgnoreCase(role != null ? role.trim() : "")) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of(
                    "success", false,
                    "message", "Chỉ Quản Trị Viên (ADMIN) mới có quyền lưu hồ sơ nhập từ PDF!"
            ));
        }
        if (employees == null || employees.isEmpty()) {
            return ResponseEntity.badRequest().body(Map.of(
                    "success", false,
                    "message", "Danh sách hồ sơ cần lưu đang trống!"
            ));
        }
        return ResponseEntity.ok(pdfNhanVienService.saveImportedEmployees(employees));
    }
}
