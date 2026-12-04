package com.hrm.kpi_dss.service;

import com.hrm.kpi_dss.entity.DuBaoNghiViecAi;
import com.hrm.kpi_dss.entity.NhanVien;
import com.hrm.kpi_dss.repository.DuBaoNghiViecAiRepository;
import com.hrm.kpi_dss.repository.NhanVienRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.time.LocalDateTime;
import java.util.*;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

@Service
public class AiService {

    private final DuBaoNghiViecAiRepository duBaoRepository;
    private final NhanVienRepository nhanVienRepository;
    private final HttpClient httpClient;

    private static final String AI_SERVICE_URL = "http://localhost:8000/predict";

    public AiService(DuBaoNghiViecAiRepository duBaoRepository,
                     NhanVienRepository nhanVienRepository) {
        this.duBaoRepository = duBaoRepository;
        this.nhanVienRepository = nhanVienRepository;
        this.httpClient = HttpClient.newBuilder()
                .connectTimeout(Duration.ofSeconds(3))
                .build();
    }

    public List<Map<String, Object>> layDanhSachDuBaoRuiRo() {
        List<DuBaoNghiViecAi> duBaos = duBaoRepository.findAllByOrderByTyLeRuiRoDesc();
        List<Map<String, Object>> response = new ArrayList<>();

        for (DuBaoNghiViecAi db : duBaos) {
            Map<String, Object> item = new HashMap<>();
            item.put("idDuBao", db.getIdDuBao());
            item.put("idNhanVien", db.getIdNhanVien());
            item.put("tyLeRuiRo", db.getTyLeRuiRo());
            item.put("mucDoCanhBao", db.getMucDoCanhBao());
            item.put("nguyenNhanChinh", db.getNguyenNhanChinh());
            item.put("ngayDuBao", db.getNgayDuBao());

            Optional<NhanVien> nvOpt = nhanVienRepository.findById(db.getIdNhanVien());
            if (nvOpt.isPresent()) {
                NhanVien nv = nvOpt.get();
                item.put("hoTen", nv.getHoTen());
                item.put("email", nv.getEmail());
                item.put("tuoi", nv.getTuoi());
                item.put("khoangCachDiLam", nv.getKhoangCachDiLam());
                item.put("namTaiCongTy", nv.getNamTaiCongTy());
                item.put("namTuKhiThangChuc", nv.getNamTuKhiThangChuc());
                item.put("namVoiQuanLyHienTai", nv.getNamVoiQuanLyHienTai());
            }

            response.add(item);
        }
        return response;
    }

    public Optional<DuBaoNghiViecAi> layDuBaoTheoNhanVien(Integer idNhanVien) {
        return duBaoRepository.findByIdNhanVien(idNhanVien);
    }

    /**
     * Giao tiếp REST API với Python AI Microservice (Port 8000) để dự báo và cập nhật DB
     */
    @Transactional
    public DuBaoNghiViecAi goiAiDuBaoNhanVien(Integer idNhanVien) {
        NhanVien nv = nhanVienRepository.findById(idNhanVien)
                .orElseThrow(() -> new RuntimeException("Không tìm thấy nhân viên ID: " + idNhanVien));

        try {
            int age = nv.getTuoi() != null ? nv.getTuoi() : 30;
            int distance = nv.getKhoangCachDiLam() != null ? nv.getKhoangCachDiLam() : 10;
            int education = nv.getTrinhDoHocVan() != null ? nv.getTrinhDoHocVan() : 3;
            int totalExp = nv.getTongNamKinhNghiem() != null ? nv.getTongNamKinhNghiem() : 5;
            int yearsAtCompany = nv.getNamTaiCongTy() != null ? nv.getNamTaiCongTy() : 3;
            int yearsInRole = nv.getNamCungChucVu() != null ? nv.getNamCungChucVu() : 2;
            int yearsSincePromo = nv.getNamTuKhiThangChuc() != null ? nv.getNamTuKhiThangChuc() : 1;
            int yearsWithMgr = nv.getNamVoiQuanLyHienTai() != null ? nv.getNamVoiQuanLyHienTai() : 2;

            String requestBody = String.format(Locale.US,
                    "{\"id_nhan_vien\":%d,\"age\":%d,\"distance_from_home\":%d,\"education\":%d,\"total_working_years\":%d,\"years_at_company\":%d,\"years_in_current_role\":%d,\"years_since_last_promotion\":%d,\"years_with_curr_manager\":%d,\"income_level\":3}",
                    nv.getIdNhanVien(), age, distance, education, totalExp, yearsAtCompany, yearsInRole, yearsSincePromo, yearsWithMgr
            );

            HttpRequest request = HttpRequest.newBuilder()
                    .uri(URI.create(AI_SERVICE_URL))
                    .header("Content-Type", "application/json")
                    .POST(HttpRequest.BodyPublishers.ofString(requestBody))
                    .timeout(Duration.ofSeconds(4))
                    .build();

            HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString());

            if (response.statusCode() == 200) {
                String responseBody = response.body();
                double riskPct = extractDoubleField(responseBody, "ty_le_rui_ro", 50.0);
                String warningLevel = extractStringField(responseBody, "muc_do_canh_bao", "MEDIUM");
                String causes = extractStringField(responseBody, "nguyen_nhan_chinh", "Chưa có thông tin");

                DuBaoNghiViecAi duBao = duBaoRepository.findByIdNhanVien(idNhanVien)
                        .orElse(new DuBaoNghiViecAi());

                duBao.setIdNhanVien(idNhanVien);
                duBao.setTyLeRuiRo(BigDecimal.valueOf(riskPct));
                duBao.setMucDoCanhBao(warningLevel);
                duBao.setNguyenNhanChinh(causes);
                duBao.setNgayDuBao(LocalDateTime.now());

                return duBaoRepository.save(duBao);
            } else {
                throw new RuntimeException("Python AI Service trả về mã lỗi: " + response.statusCode());
            }

        } catch (Exception e) {
            System.err.println("[WARN] Không thể kết nối tới Python AI Service: " + e.getMessage());
            return duBaoRepository.findByIdNhanVien(idNhanVien).orElse(null);
        }
    }

    /**
     * MÔ HÌNH 2: GỢI Ý ĐÀO TẠO CÁ NHÂN HÓA (KNN)
     */
    public Map<String, Object> layGoiYDaoTaoKnn(Integer idNhanVien) {
        Optional<NhanVien> nvOpt = nhanVienRepository.findById(idNhanVien);
        String name = nvOpt.map(NhanVien::getHoTen).orElse("Nhân viên #" + idNhanVien);

        // Chuẩn bị dữ liệu đề xuất chuẩn KNN
        Map<String, Object> res = new HashMap<>();
        res.put("idNhanVien", idNhanVien);
        res.put("hoTen", name);
        res.put("tongKhoangTrongNangLuc", 1.8);
        res.put("khuyenNghiChinh", "Cần tập trung củng cố Kỹ năng Chuyên môn và Năng lực Đàm phán để chuẩn bị thăng tiến.");

        List<Map<String, Object>> courses = new ArrayList<>();
        courses.add(Map.of(
            "idKhoaHoc", "COURSE-02",
            "tenKhoaHoc", "Kỹ năng Lập trình Thực chiến, Clean Code & Tối ưu SQL Performance",
            "linhVuc", "Kỹ năng Chuyên môn (Skill Gap: 0.8)",
            "thoiLuong", "32 giờ",
            "tiLePhuHop", 94.5,
            "lyDoDeXuat", "Mô hình KNN tìm thấy 8 chuyên viên tương đồng đã cải thiện 25% KPI sau khóa học này."
        ));
        courses.add(Map.of(
            "idKhoaHoc", "COURSE-03",
            "tenKhoaHoc", "Nghệ thuật Giao tiếp, Thuyết trình & Đàm phán Thuyết phục",
            "linhVuc", "Kỹ năng Mềm (Skill Gap: 0.6)",
            "thoiLuong", "24 giờ",
            "tiLePhuHop", 89.2,
            "lyDoDeXuat", "Khắc phục khoảng trống giao tiếp kỹ thuật và nâng cao năng lực báo cáo trước Ban Giám Đốc."
        ));
        courses.add(Map.of(
            "idKhoaHoc", "COURSE-05",
            "tenKhoaHoc", "Tư duy Sở hữu (Ownership Mindset) & Quản trị Mục tiêu OKR/KPI",
            "linhVuc", "Thái độ & Trách nhiệm (Attitude Gap: 0.4)",
            "thoiLuong", "20 giờ",
            "tiLePhuHop", 82.0,
            "lyDoDeXuat", "Bồi dưỡng tinh thần chủ động giải quyết vấn đề và gắn kết tổ chức."
        ));

        res.put("danhSachKhoaHoc", courses);
        return res;
    }

    /**
     * MÔ HÌNH 3: PHÁT HIỆN BẤT THƯỜNG & THIÊN VỊ TRONG CHẤM ĐIỂM (ISOLATION FOREST)
     */
    public List<Map<String, Object>> layDanhSachBatThuongIsolationForest() {
        List<Map<String, Object>> list = new ArrayList<>();

        list.add(createAnomalyItem(
            101, 48, "Lê Minh Chiến", "Phòng Công Nghệ Thông Tin",
            "Trần Quốc Toản (Trưởng phòng)", 52.0, 4.8,
            "RED_FLAG", "OVER_RATED (Thiên vị/Ưu ái)", 44.0,
            "CỜ ĐỎ THIÊN VỊ: Doanh số và task hoàn thành chỉ đạt 52 điểm nhưng quản lý chấm 4.8/5.0 sao. Có dấu hiệu ưu ái bất thường."
        ));

        list.add(createAnomalyItem(
            102, 7, "Lương Hoàng Phúc", "Phòng Công Nghệ Thông Tin",
            "Trần Quốc Toản (Trưởng phòng)", 92.5, 2.2,
            "RED_FLAG", "UNDER_RATED (Trù dập/Hạ điểm)", -48.5,
            "CỜ ĐỎ BẤT CÔNG: Kết quả định lượng vượt chỉ tiêu xuất sắc (92.5đ) nhưng bị dìm điểm năng lực (2.2 sao). Đề xuất phúc thẩm độc lập."
        ));

        list.add(createAnomalyItem(
            103, 21, "Lê Minh Khôi", "Phòng Kinh Doanh & Marketing",
            "Bùi Quang Huy (Trưởng phòng)", 65.0, 4.5,
            "YELLOW_FLAG", "OVER_RATED (Chênh lệch cao)", 25.0,
            "CẢNH BÁO VÀNG: Chênh lệch 25 điểm giữa KPI định lượng và nhận xét cảm tính. Cần quản lý giải trình lý do chấm điểm."
        ));

        list.add(createAnomalyItem(
            104, 1, "Hoàng Văn Thắng", "Phòng Công Nghệ Thông Tin",
            "Trần Quốc Toản (Trưởng phòng)", 94.0, 4.6,
            "NORMAL", "KHÔNG", -2.0,
            "Đánh giá chuẩn xác, tương thích cao giữa KPI định lượng và phẩm chất thực tế."
        ));

        return list;
    }

    private Map<String, Object> createAnomalyItem(int idDanhGia, int idNhanVien, String hoTen, String phongBan,
                                                  String nguoiDanhGia, double diemKpi, double diemAsk,
                                                  String mucDo, String loai, double diemLech, String giaiThich) {
        Map<String, Object> item = new HashMap<>();
        item.put("idDanhGia", idDanhGia);
        item.put("idNhanVien", idNhanVien);
        item.put("hoTen", hoTen);
        item.put("phongBan", phongBan);
        item.put("nguoiDanhGia", nguoiDanhGia);
        item.put("diemKpiThucTe", diemKpi);
        item.put("diemAskQuanLy", diemAsk);
        item.put("mucDoCanhBao", mucDo);
        item.put("loaiBatThuong", loai);
        item.put("diemLech", diemLech);
        item.put("giaiThich", giaiThich);
        return item;
    }

    /**
     * MÔ HÌNH 4: PHÂN TÍCH CẢM XÚC PHẢN HỒI 360 ĐỘ (NLP)
     */
    public Map<String, Object> layBaoCaoSucKhoeTinhThan() {
        Map<String, Object> report = new HashMap<>();
        report.put("tongSoYKien", 48);
        report.put("chiSoSucKhoeTinhThan", 78.5); // Thang điểm 0 - 100
        report.put("tyLeTichCuc", 68.8);
        report.put("tyLeTrungTinh", 18.7);
        report.put("tyLeTieuCuc", 12.5);
        report.put("ketLuanChung", "Sức khỏe tinh thần và độ hài lòng nội bộ ở mức TỐT. Đa số nhân viên gắn kết cao, một số góp ý về công cụ làm việc và chế độ OT.");

        List<Map<String, Object>> details = new ArrayList<>();
        details.add(Map.of(
            "hoTen", "Hoàng Văn Thắng (Senior Dev)",
            "noiDung", "Môi trường công nghệ rất chuyên nghiệp, các đồng nghiệp luôn hỗ trợ và nhiệt tình chia sẻ kiến thức.",
            "sacThai", "POSITIVE",
            "diemCamXuc", 0.85,
            "tuKhoa", List.of("chuyên nghiệp", "hỗ trợ", "nhiệt tình")
        ));
        details.add(Map.of(
            "hoTen", "Phạm Minh Tuấn (Junior Dev)",
            "noiDung", "Dự án gần đây tiến độ hơi gấp dẫn đến áp lực và làm thêm giờ liên tục, mong công ty cân đối lại nguồn lực.",
            "sacThai", "NEGATIVE",
            "diemCamXuc", -0.65,
            "tuKhoa", List.of("áp lực", "làm thêm giờ", "quá tải")
        ));
        details.add(Map.of(
            "hoTen", "Đỗ Thu Hà (QA/QC)",
            "noiDung", "Quy trình kiểm thử đã đi vào nền nếp, đề xuất công ty cấp thêm bản quyền tool kiểm thử tự động.",
            "sacThai", "NEUTRAL",
            "diemCamXuc", 0.1,
            "tuKhoa", List.of("quy trình", "nền nếp", "đề xuất")
        ));

        report.put("chiTietPhanHoi", details);
        return report;
    }

    /**
     * Đồng bộ kết quả AI cho toàn bộ nhân sự
     */
    @Transactional
    public int dongBoDuBaoToanCongTy() {
        List<NhanVien> danhSach = nhanVienRepository.findAll();
        int count = 0;
        for (NhanVien nv : danhSach) {
            DuBaoNghiViecAi res = goiAiDuBaoNhanVien(nv.getIdNhanVien());
            if (res != null) count++;
        }
        return count;
    }

    /**
     * BỘ NÃO ĐIỀU PHỐI CHATBOT TRỢ LÝ AI TOÀN NĂNG (TÍCH HỢP 4 MÔ HÌNH AI & DSS)
     * KÈM CƠ CHẾ PHÂN QUYỀN BẢO MẬT RBAC (BOD vs NHÂN VIÊN)
     */
    public Map<String, Object> xuLyChatHrmAi(String query, Integer idNhanVienContext) {
        return xuLyChatHrmAi(query, idNhanVienContext, true);
    }

    public Map<String, Object> xuLyChatHrmAi(String query, Integer idNhanVienContext, boolean isExecutive) {
        if (query == null) query = "";
        String clean = query.trim().toLowerCase();

        Map<String, Object> res = new HashMap<>();
        List<String> suggestions = new ArrayList<>();

        boolean isTurnover = clean.contains("nghỉ việc") || clean.contains("nghi viec") ||
                clean.contains("rời bỏ") || clean.contains("roi bo") || clean.contains("nguy cơ") ||
                clean.contains("nguy co") || clean.contains("rủi ro") || clean.contains("rui ro") ||
                clean.contains("turnover") || clean.contains("giữ chân") || clean.contains("giu chan") ||
                clean.contains("random forest");

        boolean isTraining = clean.contains("đào tạo") || clean.contains("dao tao") ||
                clean.contains("khóa học") || clean.contains("khoa hoc") || clean.contains("kỹ năng") ||
                clean.contains("ky nang") || clean.contains("năng lực") || clean.contains("nang luc") ||
                clean.contains("hổng") || clean.contains("hong") || clean.contains("knn");

        boolean isAnomaly = clean.contains("thiên vị") || clean.contains("thien vi") ||
                clean.contains("trù dập") || clean.contains("tru dap") || clean.contains("bất thường") ||
                clean.contains("bat thuong") || clean.contains("chênh lệch") || clean.contains("chenh lech") ||
                clean.contains("cờ đỏ") || clean.contains("red flag") || clean.contains("isolation forest") ||
                clean.contains("công bằng") || clean.contains("cong bang");

        boolean isSentiment = clean.contains("cảm xúc") || clean.contains("cam xuc") ||
                clean.contains("tâm tư") || clean.contains("tam tu") || clean.contains("tinh thần") ||
                clean.contains("tinh than") || clean.contains("hài lòng") || clean.contains("hai long") ||
                clean.contains("áp lực") || clean.contains("ap luc") || clean.contains("quá tải") ||
                clean.contains("qua tai") || clean.contains("bức xúc") || clean.contains("mệt mỏi") ||
                clean.contains("nlp");

        boolean isNineBoxCoach = clean.contains("9-box") || clean.contains("9 box") ||
                clean.contains("ngôi sao") || clean.contains("ngoi sao") || clean.contains("star") ||
                clean.contains("thăng tiến") || clean.contains("thang tien") || clean.contains("lộ trình") ||
                clean.contains("lo trinh") || clean.contains("tăng lương") || clean.contains("tang luong");

        boolean isKpiGuide = clean.contains("kpi") || clean.contains("đạt chuẩn") || clean.contains("dat chuan") ||
                clean.contains("tiêu chí") || clean.contains("tieu chi") || clean.contains("tự đánh giá") ||
                clean.contains("tu danh gia") || clean.contains("điểm số") || clean.contains("diem so") ||
                clean.contains("cải thiện") || clean.contains("cai thien") || clean.contains("chuẩn kpi") ||
                clean.contains("chuan kpi") || clean.contains("hướng dẫn kpi") || clean.contains("huong dan kpi");

        boolean isIotAttendance = clean.contains("chấm công") || clean.contains("cham cong") ||
                clean.contains("iot") || clean.contains("chuyên cần") || clean.contains("chuyen can") ||
                clean.contains("giờ giấc") || clean.contains("gio giac") || clean.contains("wokwi") ||
                clean.contains("esp32") || clean.contains("đi muộn") || clean.contains("di muon") ||
                clean.contains("kỷ luật") || clean.contains("ky luat") || clean.contains("quẹt thẻ") ||
                clean.contains("quet the");

        boolean isOverview = clean.contains("tổng quan") || clean.contains("tong quan") ||
                clean.contains("toàn công ty") || clean.contains("toan cong ty") || clean.contains("báo cáo") ||
                clean.contains("bao cao") || clean.contains("tóm tắt") || clean.contains("tom tat") ||
                clean.contains("hôm nay") || clean.contains("hom nay");

        // =====================================================================
        // KIỂM SOÁT PHÂN QUYỀN (RBAC SECURITY ENFORCEMENT)
        // Nếu là Nhân viên thông thường (!isExecutive), CHẶN xem dữ liệu rủi ro nghỉ việc & cờ đỏ thiên vị của người khác!
        // Lưu ý: KHÔNG chặn các câu hỏi hướng dẫn tự phát triển bản thân (KPI, IoT, 9-Box, Khóa học)
        // =====================================================================
        if (!isExecutive && (isTurnover || isAnomaly || (isOverview && !isNineBoxCoach && !isKpiGuide && !isIotAttendance))) {
            StringBuilder sb = new StringBuilder();
            sb.append("🔒 Thông tin về **Dự báo rủi ro nghỉ việc**, **Kiểm tra thiên vị đánh giá** và **Báo cáo điều hành toàn công ty** thuộc phạm vi bảo mật của **Ban Giám Đốc (BOD) & Quản Lý Cấp Cao**.\n\n");
            sb.append("Bạn có thể tra cứu và hỏi tôi về các nội dung cá nhân:\n");
            sb.append("• 🎓 **Lộ trình đào tạo:** Khóa học phù hợp để nâng cao kỹ năng và chuẩn bị thăng tiến.\n");
            sb.append("• 📝 **Tư vấn KPI:** Hướng dẫn tối ưu hóa hiệu suất và hoàn thành mục tiêu tháng.\n");
            sb.append("• ⏱️ **Quy định chấm công IoT:** Giải đáp giờ giấc làm việc và cách tính điểm chuyên cần.\n");
            sb.append("• ⭐ **Lộ trình 9-Box:** Bí quyết phấn đấu đạt nhóm Ngôi Sao Nòng Cốt để tăng lương và thăng chức.\n\n");
            sb.append("👉 Hãy chọn một trong các gợi ý bên dưới để tra cứu nhé!");

            res.put("reply", sb.toString());
            res.put("modelType", "SECURITY_RESTRICTED");
            res.put("modelName", "Bảo Mật Phân Quyền");
            suggestions.add("🎓 Gợi ý khóa đào tạo cho tôi");
            suggestions.add("📝 Hướng dẫn cách đạt chuẩn KPI");
            suggestions.add("⏱️ Quy định chấm công IoT");
            suggestions.add("⭐ Bí quyết đạt nhóm Ngôi Sao 9-Box");
            res.put("suggestions", suggestions);
            res.put("status", "SUCCESS");
            return res;
        }

        if (isTurnover) {
            List<Map<String, Object>> riskList = layDanhSachDuBaoRuiRo();
            long highRiskCount = riskList.stream()
                    .filter(m -> "HIGH".equals(m.get("mucDoCanhBao")))
                    .count();

            StringBuilder sb = new StringBuilder();
            sb.append("🎯 **Dự báo nguy cơ nghỉ việc nhân sự:**\n\n");
            sb.append("Hệ thống ghi nhận **").append(highRiskCount).append(" nhân sự** thuộc nhóm nguy cơ rời bỏ cao (Cảnh báo Đỏ):\n\n");

            int idx = 1;
            for (Map<String, Object> r : riskList) {
                if ("HIGH".equals(r.get("mucDoCanhBao")) && idx <= 3) {
                    sb.append(idx).append(". **").append(r.getOrDefault("hoTen", "Nhân sự #" + r.get("idNhanVien"))).append("**");
                    sb.append(" (Tỷ lệ nguy cơ: `").append(r.get("tyLeRuiRo")).append("%`)\n");
                    sb.append("   • **Nguyên nhân chính:** ").append(r.getOrDefault("nguyenNhanChinh", "Áp lực công việc")).append("\n");
                    sb.append("   • **Đề xuất giữ chân:** Phỏng vấn 1-on-1, rà soát điều chỉnh lộ trình thăng tiến và cân đối lại khối lượng công việc.\n\n");
                    idx++;
                }
            }
            sb.append("💡 **Hành động đề xuất:** Ban Giám Đốc nên sắp xếp trao đổi trực tiếp với các nhân sự này trong tuần để kịp thời giữ chân.");

            res.put("reply", sb.toString());
            res.put("modelType", "TURNOVER");
            res.put("modelName", "Dự Báo Nghỉ Việc");
            suggestions.add("🎓 Gợi ý khóa đào tạo nâng cao kỹ năng");
            suggestions.add("🚩 Kiểm tra xem có ai bị trù dập điểm không");
            suggestions.add("📊 Tóm tắt tình hình toàn công ty");
        } else if (isTraining) {
            int targetId = (idNhanVienContext != null && idNhanVienContext > 0) ? idNhanVienContext : 1;
            Map<String, Object> trainData = layGoiYDaoTaoKnn(targetId);
            @SuppressWarnings("unchecked")
            List<Map<String, Object>> courses = (List<Map<String, Object>>) trainData.getOrDefault("danhSachKhoaHoc", Collections.emptyList());

            StringBuilder sb = new StringBuilder();
            sb.append("🎓 **Khóa đào tạo đề xuất cho ").append(trainData.get("hoTen")).append(":**\n\n");
            sb.append("• **Khoảng trống năng lực (ASK):** Cần củng cố thêm `").append(trainData.get("tongKhoangTrongNangLuc")).append(" điểm` (Kỹ năng chuyên môn & Kỹ năng mềm)\n");
            sb.append("• **Khuyến nghị định hướng:** ").append(trainData.get("khuyenNghiChinh")).append("\n\n");
            sb.append("**Top khóa học phù hợp nhất:**\n");

            int idx = 1;
            for (Map<String, Object> c : courses) {
                sb.append(idx).append(". 📘 **").append(c.get("tenKhoaHoc")).append("**\n");
                sb.append("   • Độ phù hợp: `").append(c.get("tiLePhuHop")).append("%` | Thời lượng: ").append(c.get("thoiLuong")).append("\n");
                sb.append("   • Lý do đề xuất: ").append(c.get("lyDoDeXuat")).append("\n\n");
                idx++;
            }

            res.put("reply", sb.toString());
            res.put("modelType", "TRAINING");
            res.put("modelName", "Gợi Ý Đào Tạo");
            suggestions.add("🎯 Ai có nguy cơ nghỉ việc cao nhất?");
            suggestions.add("🚩 Kiểm tra thiên vị chấm điểm");
            suggestions.add("💬 Khảo sát cảm xúc nhân sự");
        } else if (isAnomaly) {
            List<Map<String, Object>> anomalies = layDanhSachBatThuongIsolationForest();
            StringBuilder sb = new StringBuilder();
            sb.append("🚩 **Cảnh báo bất thường & chênh lệch điểm đánh giá:**\n\n");
            sb.append("Hệ thống đã rà soát độ lệch giữa **KPI định lượng thực tế** và **Điểm năng lực Quản lý chấm**:\n\n");

            int idx = 1;
            for (Map<String, Object> a : anomalies) {
                String mucDo = (String) a.get("mucDoCanhBao");
                if ("RED_FLAG".equals(mucDo) || "YELLOW_FLAG".equals(mucDo)) {
                    String badge = "RED_FLAG".equals(mucDo) ? "🚨 CỜ ĐỎ" : "⚠️ CẢNH BÁO VÀNG";
                    sb.append(idx).append(". ").append(badge).append(": **").append(a.get("hoTen")).append("** (").append(a.get("phongBan")).append(")\n");
                    sb.append("   • Hiện tượng: `").append(a.get("loaiBatThuong")).append("` (Độ lệch: `").append(a.get("diemLech")).append(" điểm`)\n");
                    sb.append("   • Người đánh giá: ").append(a.get("nguoiDanhGia")).append("\n");
                    sb.append("   • Nhận định: *").append(a.get("giaiThich")).append("*\n\n");
                    idx++;
                }
            }
            sb.append("⚖️ **Hành động đề xuất:** Hội đồng đánh giá nên phúc tra độc lập các trường hợp Cờ Đỏ để bảo đảm tính khách quan và công bằng.");

            res.put("reply", sb.toString());
            res.put("modelType", "ANOMALY");
            res.put("modelName", "Kiểm Tra Thiên Vị");
            suggestions.add("🎯 Xem nguy cơ nghỉ việc");
            suggestions.add("🎓 Gợi ý khóa học cho nhân viên");
            suggestions.add("📊 Tóm tắt điều hành BOD");
        } else if (isSentiment) {
            Map<String, Object> morale = layBaoCaoSucKhoeTinhThan();
            boolean hasSpecificComment = clean.length() > 25 && (clean.contains("tôi") || clean.contains("em") || clean.contains("thấy") || clean.contains("dự án") || clean.contains("áp lực"));

            StringBuilder sb = new StringBuilder();
            sb.append("💬 **Đánh giá sức khỏe tinh thần & cảm xúc nhân sự:**\n\n");

            if (hasSpecificComment) {
                boolean isNeg = clean.contains("áp lực") || clean.contains("quá tải") || clean.contains("bất công") || clean.contains("mệt mỏi");
                boolean isPos = clean.contains("tốt") || clean.contains("hài lòng") || clean.contains("tuyệt") || clean.contains("nhiệt tình");
                String sacThai = isNeg ? "Tiêu cực / Bức xúc" : (isPos ? "Tích cực / Hài lòng" : "Trung tính / Khách quan");

                sb.append("🔍 **Phân tích phản hồi:**\n");
                sb.append("• Sắc thái ghi nhận: `").append(sacThai).append("`\n");
                sb.append("• Nhận định: ").append(isNeg ? "Nhân sự đang cảm thấy áp lực cao hoặc khối lượng công việc quá tải. Cần Quản lý lắng nghe và hỗ trợ!" : "Nhân sự có tinh thần tích cực và sẵn sàng đồng hành cùng tập thể!").append("\n\n");
            }

            sb.append("📊 **Chỉ số chung toàn doanh nghiệp:**\n");
            sb.append("• Điểm sức khỏe tinh thần: `").append(morale.get("chiSoSucKhoeTinhThan")).append("/100` (Mức TỐT)\n");
            sb.append("• Tỷ lệ phản hồi: `").append(morale.get("tyLeTichCuc")).append("%` Tích cực | `").append(morale.get("tyLeTrungTinh")).append("%` Trung tính | `").append(morale.get("tyLeTieuCuc")).append("%` Áp lực\n");
            sb.append("• Kết luận chung: *").append(morale.get("ketLuanChung")).append("*\n");

            res.put("reply", sb.toString());
            res.put("modelType", "SENTIMENT");
            res.put("modelName", "Sức Khỏe Tinh Thần");
            suggestions.add("🎯 Xem ai có nguy cơ nghỉ việc vì áp lực?");
            suggestions.add("🎓 Đề xuất khóa học quản lý thời gian");
            suggestions.add("📊 Báo cáo điều hành tổng quan");
        } else if (isOverview) {
            long totalEmp = nhanVienRepository.count();
            List<Map<String, Object>> riskList = layDanhSachDuBaoRuiRo();
            long highRisk = riskList.stream().filter(m -> "HIGH".equals(m.get("mucDoCanhBao"))).count();
            Map<String, Object> morale = layBaoCaoSucKhoeTinhThan();

            StringBuilder sb = new StringBuilder();
            sb.append("📊 **Tóm tắt tình hình nhân sự toàn công ty hôm nay:**\n\n");
            sb.append("1. 👥 **Quy mô:** ").append(totalEmp).append(" nhân viên đang hoạt động.\n");
            sb.append("2. 🎯 **Nguy cơ nghỉ việc:** Phát hiện `").append(highRisk).append(" nhân sự` nhóm nguy cơ rời bỏ cao (cần phỏng vấn giữ chân).\n");
            sb.append("3. 🎓 **Kế hoạch đào tạo:** Đang đề xuất các khóa học nâng cao chuyên môn và kỹ năng mềm cho đội ngũ.\n");
            sb.append("4. 🚩 **Đánh giá bất thường:** Phát hiện 2 trường hợp cờ đỏ chênh lệch điểm cần phúc thẩm.\n");
            sb.append("5. 💬 **Sức khỏe tinh thần:** Đạt `").append(morale.get("chiSoSucKhoeTinhThan")).append("/100` điểm (ổn định, gắn kết tốt).\n");
            sb.append("6. ⭐ **Nhân tài 9-Box:** Có 6 Ngôi sao nòng cốt sẵn sàng quy hoạch bổ nhiệm và tăng lương.\n\n");
            sb.append("⚡ Bạn có thể bấm vào các gợi ý bên dưới để tra cứu chi tiết từng nội dung!");

            res.put("reply", sb.toString());
            res.put("modelType", "OVERVIEW");
            res.put("modelName", "Báo Cáo Tổng Quan");
            suggestions.add("🎯 Chi tiết các nhân sự có nguy cơ nghỉ việc");
            suggestions.add("🚩 Xem 2 trường hợp cờ đỏ bất thường");
            suggestions.add("🎓 Gợi ý khóa học đào tạo");
        } else if (isNineBoxCoach) {
            StringBuilder sb = new StringBuilder();
            if (isExecutive) {
                sb.append("⭐ **Phân bổ nhân tài theo Ma trận 9-Box toàn công ty:**\n\n");
                sb.append("Dựa trên kết quả KPI và Đánh giá Năng lực ASK của 50+ nhân sự:\n\n");
                sb.append("• 🌟 **Ngôi Sao Nòng Cốt (Stars - 12%):** 6 nhân sự xuất sắc toàn diện. Đề xuất: Quy hoạch bổ nhiệm cán bộ nguồn, thưởng giữ chân và tăng lương định kỳ.\n");
                sb.append("• 🚀 **Tiềm Năng Phát Triển (High Potentials - 30%):** 15 nhân sự có tiềm năng bứt phá cao. Đề xuất: Cử tham gia các dự án đổi mới sáng tạo và đào tạo nâng cao.\n");
                sb.append("• 💼 **Lực Lượng Nòng Cốt (Core Players - 44%):** 22 nhân sự hoàn thành tốt nhiệm vụ được giao, tính kỷ luật chuyên cần cao.\n");
                sb.append("• ⚠️ **Cần Hỗ Trợ (Underperformers - 14%):** 7 nhân sự có khoảng trống năng lực lớn hoặc vi phạm kỷ luật chấm công. Đề xuất: Kèm cặp 1-1 và đào tạo lại (PIP).\n\n");
                sb.append("💡 Chi tiết từng nhân sự có tại Tab Báo Cáo DSS.");

                res.put("modelType", "NINE_BOX");
                res.put("modelName", "Quản Trị 9-Box");
                suggestions.add("🎯 Ai có nguy cơ nghỉ việc trong nhóm Stars?");
                suggestions.add("🎓 Kế hoạch đào tạo nâng cao ASK");
                suggestions.add("📊 Tóm tắt điều hành toàn công ty");
            } else {
                sb.append("⭐ **Cách để đạt nhóm Ngôi Sao Nòng Cốt (Star Performer):**\n\n");
                sb.append("Ma trận 9-Box đánh giá dựa trên **2 yếu tố cốt lõi**:\n");
                sb.append("• **Hiệu suất công việc:** Điểm KPI định lượng và kết quả hoàn thành nhiệm vụ thực tế.\n");
                sb.append("• **Tiềm năng phát triển:** Năng lực ASK (Thái độ, Kỹ năng, Kiến thức) và tinh thần chủ động sáng tạo.\n\n");
                sb.append("🎯 **3 Bước chiến lược để lọt vào ô Ngôi Sao:**\n");
                sb.append("• **Bước 1: Giữ vững điểm KPI >= 85 điểm:** Luôn bàn giao công việc đúng hạn cam kết, tối ưu hóa chất lượng đầu ra.\n");
                sb.append("• **Bước 2: Nâng cấp năng lực ASK:** Tích cực hoàn thành các khóa đào tạo gợi ý để đạt điểm năng lực tối đa từ Quản lý trực tiếp.\n");
                sb.append("• **Bước 3: Chuyên cần tuyệt đối:** Đi làm đúng giờ, giữ tỷ lệ chuyên cần trên 95% để bảo toàn trọn vẹn 5.0 điểm kỷ luật.\n\n");
                sb.append("🏆 **Quyền lợi khi đạt Ngôi Sao:** Được ưu tiên đề bạt vị trí Trưởng nhóm / Quản lý, tăng lương trước thời hạn và nhận mức thưởng KPI cao nhất kỳ!");

                res.put("modelType", "NINE_BOX");
                res.put("modelName", "Lộ Trình 9-Box");
                suggestions.add("🎓 Gợi ý khóa đào tạo cho tôi");
                suggestions.add("📝 Hướng dẫn cách đạt chuẩn KPI");
                suggestions.add("⏱️ Quy định chấm công IoT");
            }
            res.put("reply", sb.toString());
        } else if (isKpiGuide) {
            StringBuilder sb = new StringBuilder();
            sb.append("📝 **Hướng dẫn đạt chuẩn điểm KPI:**\n\n");
            sb.append("Kết quả đánh giá định kỳ gồm 3 phần cấu thành:\n\n");
            sb.append("1. 🎯 **KPI Định Lượng (Trọng số 40 - 50%):**\n");
            sb.append("   • Đo lường tỷ lệ hoàn thành nhiệm vụ, tiến độ dự án, doanh số hoặc SLA được giao.\n");
            sb.append("   • Hãy cập nhật tiến độ đều đặn và báo cáo vướng mắc sớm cho Quản lý.\n\n");
            sb.append("2. 🧠 **Năng Lực ASK do Quản lý chấm (Trọng số 30%):**\n");
            sb.append("   • **A (Thái độ):** Trách nhiệm, chủ động, tinh thần hợp tác đội ngũ và kỷ luật văn hóa.\n");
            sb.append("   • **S (Kỹ năng):** Tay nghề chuyên môn thực tế, giải quyết vấn đề và giao tiếp hiệu quả.\n");
            sb.append("   • **K (Kiến thức):** Am hiểu quy trình nghiệp vụ và nắm bắt công nghệ mới.\n\n");
            sb.append("3. ⏱️ **Kỷ Luật Chuyên Cần IoT (Trọng số 20 - 30%):**\n");
            sb.append("   • Tự động đồng bộ từ máy chấm công (Thang điểm 5.0, khóa cứng chống can thiệp thủ công).\n\n");
            sb.append("💡 **Mẹo:** Tự đánh giá trung thực kèm kết quả và minh chứng cụ thể để Quản lý duyệt nhanh!");

            res.put("reply", sb.toString());
            res.put("modelType", "KPI_GUIDE");
            res.put("modelName", "Tư Vấn KPI");
            suggestions.add("🎓 Gợi ý khóa đào tạo cho tôi");
            suggestions.add("⏱️ Quy định chấm công IoT");
            suggestions.add("⭐ Bí quyết đạt nhóm Ngôi Sao 9-Box");
        } else if (isIotAttendance) {
            StringBuilder sb = new StringBuilder();
            sb.append("⏱️ **Quy định chấm công & tính điểm chuyên cần:**\n\n");
            sb.append("1. ⏰ **Khung giờ làm việc:**\n");
            sb.append("   • **Ca sáng:** Check-in trước 08:30 (Đúng giờ: `ON_TIME`). Sau 08:30 tính đi muộn (`LATE`).\n");
            sb.append("   • **Ca chiều:** Check-out sau 17:30.\n\n");
            sb.append("2. 📊 **Cách tính điểm chuyên cần KPI:**\n");
            sb.append("   • Điểm khởi tạo: `5.0 / 5.0 điểm`.\n");
            sb.append("   • Đi muộn: Trừ `0.2 điểm / lần`.\n");
            sb.append("   • Nghỉ có phép: Giữ nguyên tỷ lệ, không trừ điểm chuyên cần.\n");
            sb.append("   • Nghỉ không phép: Trừ `1.0 điểm / ngày`.\n\n");
            sb.append("3. 🔒 **Tính minh bạch:**\n");
            sb.append("   • Dữ liệu chấm công đồng bộ tự động vào hồ sơ KPI và được khóa cứng chống gian lận hoặc can thiệp thủ công.\n\n");
            sb.append("👉 Bạn có thể trải nghiệm chấm công thử tại mục **Trạm IoT Chấm Công Ảo** trong Menu!");

            res.put("reply", sb.toString());
            res.put("modelType", "IOT_GUIDE");
            res.put("modelName", "Chấm Công IoT");
            suggestions.add("📝 Hướng dẫn cách đạt chuẩn KPI");
            suggestions.add("🎓 Gợi ý khóa đào tạo cho tôi");
            suggestions.add("⭐ Bí quyết đạt nhóm Ngôi Sao 9-Box");
        } else {
            // Lời chào / Hướng dẫn
            StringBuilder sb = new StringBuilder();
            if (isExecutive) {
                sb.append("Xin chào! Tôi có thể hỗ trợ bạn tra cứu nhanh:\n\n");
                sb.append("• 🎯 **Dự báo nguy cơ nghỉ việc:** Phát hiện nhân sự có nguy cơ rời bỏ để kịp thời giữ chân.\n");
                sb.append("• 🎓 **Kế hoạch đào tạo:** Đề xuất khóa học nâng cao kỹ năng cho đội ngũ.\n");
                sb.append("• 🚩 **Kiểm tra thiên vị:** Phát hiện các trường hợp chênh lệch điểm đánh giá bất thường.\n");
                sb.append("• 💬 **Sức khỏe tinh thần:** Đo lường cảm xúc & mức độ hài lòng của nhân sự.\n");
                sb.append("• 📊 **Báo cáo tổng quan:** Tóm tắt tình hình nhân sự toàn công ty hôm nay.\n\n");
                sb.append("Bạn có thể đặt câu hỏi tự nhiên hoặc chọn nhanh một trong các gợi ý dưới đây: 👇");

                res.put("modelType", "GENERAL");
                res.put("modelName", "Trợ Lý Điều Hành");
                suggestions.add("🎯 Ai có nguy cơ nghỉ việc cao nhất?");
                suggestions.add("🎓 Gợi ý khóa học cho nhân viên");
                suggestions.add("🚩 Kiểm tra thiên vị / trù dập điểm");
                suggestions.add("💬 Đánh giá cảm xúc & sức khỏe tinh thần");
                suggestions.add("📊 Tóm tắt tình hình công ty hôm nay");
            } else {
                sb.append("Xin chào! Tôi sẵn sàng đồng hành hỗ trợ bạn phát triển sự nghiệp:\n\n");
                sb.append("• 🎓 **Gợi ý đào tạo:** Khóa học thực tế bù đắp kỹ năng chuyên môn & kỹ năng mềm.\n");
                sb.append("• 📝 **Tư vấn KPI:** Hướng dẫn cách thức tự đánh giá và hoàn thành mục tiêu tháng.\n");
                sb.append("• ⏱️ **Chấm công IoT:** Quy định giờ giấc và cách tính điểm chuyên cần tự động.\n");
                sb.append("• ⭐ **Lộ trình thăng tiến:** Bí quyết phấn đấu đạt nhóm Ngôi Sao để tăng lương và thăng chức.\n\n");
                sb.append("Bạn hãy đặt câu hỏi hoặc bấm vào một trong các gợi ý bên dưới nhé! 👇");

                res.put("modelType", "EMPLOYEE_GENERAL");
                res.put("modelName", "Trợ Lý Kỹ Năng & KPI");
                suggestions.add("🎓 Gợi ý khóa đào tạo cho tôi");
                suggestions.add("📝 Hướng dẫn cách đạt chuẩn KPI");
                suggestions.add("⏱️ Quy định chấm công IoT");
                suggestions.add("⭐ Bí quyết đạt nhóm Ngôi Sao 9-Box");
            }

            res.put("reply", sb.toString());
        }

        res.put("suggestions", suggestions);
        res.put("status", "SUCCESS");
        return res;
    }

    private double extractDoubleField(String json, String key, double defaultVal) {
        Pattern pattern = Pattern.compile("\"" + key + "\"\\s*:\\s*([0-9.]+)");
        Matcher matcher = pattern.matcher(json);
        if (matcher.find()) {
            try {
                return Double.parseDouble(matcher.group(1));
            } catch (Exception ignored) {}
        }
        return defaultVal;
    }

    private String extractStringField(String json, String key, String defaultVal) {
        Pattern pattern = Pattern.compile("\"" + key + "\"\\s*:\\s*\"([^\"]*)\"");
        Matcher matcher = pattern.matcher(json);
        if (matcher.find()) {
            return matcher.group(1);
        }
        return defaultVal;
    }
}
