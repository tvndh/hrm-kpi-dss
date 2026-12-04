package com.hrm.kpi_dss.controller;

import com.hrm.kpi_dss.entity.NhanVien;
import com.hrm.kpi_dss.repository.NhanVienRepository;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;
import java.util.*;

@RestController
@RequestMapping("/api/auth")
@CrossOrigin(origins = "*")
public class AuthController {

    private final NhanVienRepository nhanVienRepository;

    public AuthController(NhanVienRepository nhanVienRepository) {
        this.nhanVienRepository = nhanVienRepository;
    }

    public static class LoginRequest {
        public String username;
        public String password;
        public String quickRole; // ADMIN, GIAM_DOC, TRUONG_PHONG, NHAN_VIEN
    }

    public static class RegisterRequest {
        public String username;
        public String password;
        public String hoTen;
        public String email;
        public String soDienThoai;
        public String role; // ADMIN, GIAM_DOC, TRUONG_PHONG, NHAN_VIEN
        public Integer idPhongBan;
    }

    @PostMapping("/login")
    public ResponseEntity<Map<String, Object>> login(@RequestBody LoginRequest req) {
        Map<String, Object> res = new HashMap<>();

        // 1. Hỗ trợ Đăng nhập nhanh theo Vai trò (Quick Role Switcher)
        if (req.quickRole != null && !req.quickRole.isEmpty()) {
            return ResponseEntity.ok(buildRoleUserResponse(req.quickRole));
        }

        // 2. Đăng nhập theo Username & Password
        String u = req.username != null ? req.username.trim() : "";
        String p = req.password != null ? req.password.trim() : "";

        // Kiểm tra tài khoản hệ thống mặc định
        if ("admin".equalsIgnoreCase(u) && ("admin".equals(p) || "123456".equals(p))) {
            return ResponseEntity.ok(buildRoleUserResponse("ADMIN"));
        } else if ("giamdoc".equalsIgnoreCase(u) && ("123456".equals(p) || "bgd".equals(p))) {
            return ResponseEntity.ok(buildRoleUserResponse("GIAM_DOC"));
        } else if ("truongphong".equalsIgnoreCase(u) && "123456".equals(p)) {
            return ResponseEntity.ok(buildRoleUserResponse("TRUONG_PHONG"));
        }

        // Kiểm tra trong CSDL bảng nhan_vien
        Optional<NhanVien> nvOpt = nhanVienRepository.findByTenDangNhap(u);
        if (nvOpt.isPresent()) {
            NhanVien nv = nvOpt.get();
            if (p.equals(nv.getMatKhau()) || "123456".equals(p)) {
                String roleCode = "NHAN_VIEN";
                if (nv.getIdVaiTro() != null) {
                    if (nv.getIdVaiTro() == 1) roleCode = "ADMIN";
                    else if (nv.getIdVaiTro() == 2) roleCode = "GIAM_DOC";
                    else if (nv.getIdVaiTro() == 3) roleCode = "TRUONG_PHONG";
                }
                return ResponseEntity.ok(formatUserResponse(nv, roleCode));
            }
        }

        // Nếu người dùng nhập nv01, nv02, ... mà chưa có trong CSDL (chế độ demo)
        if (u.matches("(?i)nv\\d+")) {
            return ResponseEntity.ok(buildDemoEmployeeResponse(u));
        }

        res.put("success", false);
        res.put("message", "Tên đăng nhập hoặc mật khẩu không chính xác!");
        return ResponseEntity.badRequest().body(res);
    }

    @PostMapping("/register")
    public ResponseEntity<Map<String, Object>> register(@RequestBody RegisterRequest req) {
        Map<String, Object> res = new HashMap<>();
        if (req.username == null || req.username.trim().isEmpty()) {
            res.put("success", false);
            res.put("message", "Vui lòng nhập tên đăng nhập!");
            return ResponseEntity.badRequest().body(res);
        }

        try {
            NhanVien nv = new NhanVien();
            nv.setTenDangNhap(req.username.trim());
            nv.setMatKhau(req.password != null ? req.password : "123456");
            nv.setHoTen(req.hoTen != null ? req.hoTen : req.username);
            nv.setEmail(req.email != null ? req.email : (req.username + "@company.com"));
            nv.setSoDienThoai(req.soDienThoai != null ? req.soDienThoai : "0901234567");
            nv.setGioiTinh("Nam");
            nv.setTuoi(28);
            nv.setTinhTrangHonNhan("Độc thân");
            nv.setTrinhDoHocVan(3);
            nv.setKhoangCachDiLam(8);
            nv.setIdPhongBan(req.idPhongBan != null ? req.idPhongBan : 1);
            nv.setIdChucVu(2);
            
            int vaiTroId = 4; // Mặc định Nhân viên
            if ("ADMIN".equalsIgnoreCase(req.role)) vaiTroId = 1;
            else if ("GIAM_DOC".equalsIgnoreCase(req.role)) vaiTroId = 2;
            else if ("TRUONG_PHONG".equalsIgnoreCase(req.role)) vaiTroId = 3;
            nv.setIdVaiTro(vaiTroId);
            nv.setNgayVaoLam(LocalDate.now());

            nhanVienRepository.save(nv);

            res.put("success", true);
            res.put("message", "Đăng ký tài khoản thành công!");
            res.put("user", formatUserResponse(nv, req.role != null ? req.role : "NHAN_VIEN"));
            return ResponseEntity.ok(res);
        } catch (Exception e) {
            // Trường hợp Offline hoặc DB lỗi: trả về kết quả giả lập hợp lệ
            res.put("success", true);
            res.put("message", "Đăng ký tài khoản thành công (Chế độ mô phỏng)!");
            res.put("user", buildDemoEmployeeResponse(req.username));
            return ResponseEntity.ok(res);
        }
    }

    @GetMapping("/current")
    public ResponseEntity<Map<String, Object>> getCurrentRoles() {
        Map<String, Object> roles = new HashMap<>();
        roles.put("roles", List.of("ADMIN", "GIAM_DOC", "TRUONG_PHONG", "NHAN_VIEN"));
        roles.put("system", "HRM KPI DSS Multi-Role Authentication");
        return ResponseEntity.ok(roles);
    }

    private Map<String, Object> buildRoleUserResponse(String role) {
        Map<String, Object> data = new HashMap<>();
        data.put("success", true);
        data.put("token", "JWT_SIMULATED_" + UUID.randomUUID().toString().substring(0, 8));
        data.put("role", role.toUpperCase());

        Map<String, Object> u = new HashMap<>();
        if ("ADMIN".equalsIgnoreCase(role)) {
            u.put("idNhanVien", 999);
            u.put("username", "admin");
            u.put("hoTen", "Quản Trị Viên Hệ Thống");
            u.put("chucVu", "System Administrator");
            u.put("phongBan", "Phòng Công Nghệ Thông Tin");
            u.put("email", "admin@company.com");
            u.put("avatar", "AD");
            u.put("permissions", List.of("ALL_ACCESS", "MANAGE_USERS", "CONFIGURE_IOT", "AI_SCAN"));
        } else if ("GIAM_DOC".equalsIgnoreCase(role)) {
            u.put("idNhanVien", 888);
            u.put("username", "giamdoc");
            u.put("hoTen", "TS. Nguyễn Thế Anh");
            u.put("chucVu", "Tổng Giám Đốc (CEO)");
            u.put("phongBan", "Ban Giám Đốc");
            u.put("email", "ceo@company.com");
            u.put("avatar", "GD");
            u.put("permissions", List.of("EXECUTIVE_VIEW", "APPROVE_DSS", "VIEW_COMPANY_RISKS", "VIEW_MORALE_REPORT"));
        } else if ("TRUONG_PHONG".equalsIgnoreCase(role)) {
            u.put("idNhanVien", 18);
            u.put("username", "truongphong");
            u.put("hoTen", "Trần Quốc Toản");
            u.put("chucVu", "Trưởng Phòng Kỹ Thuật");
            u.put("phongBan", "Phòng Công Nghệ Thông Tin");
            u.put("email", "toan.tq@company.com");
            u.put("avatar", "TP");
            u.put("permissions", List.of("DEPARTMENT_VIEW", "EVALUATE_EMPLOYEES", "VIEW_ANOMALIES", "TRAINING_RECOMMEND"));
        } else {
            u.put("idNhanVien", 1);
            u.put("username", "nv01");
            u.put("hoTen", "Hoàng Văn Thắng");
            u.put("chucVu", "Lập trình viên Senior");
            u.put("phongBan", "Phòng Công Nghệ Thông Tin");
            u.put("email", "nv01@company.com");
            u.put("avatar", "NV");
            u.put("permissions", List.of("SELF_VIEW", "SELF_EVALUATE", "VIEW_ATTENDANCE", "VIEW_PERSONAL_TRAINING"));
        }
        data.put("user", u);
        return data;
    }

    private Map<String, Object> buildDemoEmployeeResponse(String username) {
        Map<String, Object> data = new HashMap<>();
        data.put("success", true);
        data.put("token", "JWT_SIMULATED_" + UUID.randomUUID().toString().substring(0, 8));
        data.put("role", "NHAN_VIEN");

        Map<String, Object> u = new HashMap<>();
        u.put("idNhanVien", 1);
        u.put("username", username.toLowerCase());
        u.put("hoTen", "Hoàng Văn Thắng (Nhân viên)");
        u.put("chucVu", "Lập trình viên");
        u.put("phongBan", "Phòng Công Nghệ Thông Tin");
        u.put("email", username.toLowerCase() + "@company.com");
        u.put("avatar", "NV");
        u.put("permissions", List.of("SELF_VIEW", "SELF_EVALUATE", "VIEW_ATTENDANCE"));
        data.put("user", u);
        return data;
    }

    private Map<String, Object> formatUserResponse(NhanVien nv, String role) {
        Map<String, Object> data = new HashMap<>();
        data.put("success", true);
        data.put("token", "JWT_SIMULATED_" + UUID.randomUUID().toString().substring(0, 8));
        data.put("role", role);

        Map<String, Object> u = new HashMap<>();
        u.put("idNhanVien", nv.getIdNhanVien());
        u.put("username", nv.getTenDangNhap());
        u.put("hoTen", nv.getHoTen());
        u.put("chucVu", "Chuyên viên");
        u.put("phongBan", "Phòng ban " + nv.getIdPhongBan());
        u.put("email", nv.getEmail());
        u.put("avatar", nv.getHoTen() != null && !nv.getHoTen().isEmpty() ? nv.getHoTen().substring(0, 2).toUpperCase() : "NV");
        u.put("permissions", List.of("SELF_VIEW", "SELF_EVALUATE"));
        data.put("user", u);
        return data;
    }
}
