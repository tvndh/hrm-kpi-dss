package com.hrm.kpi_dss.controller;

import com.hrm.kpi_dss.entity.DuBaoNghiViecAi;
import com.hrm.kpi_dss.service.AiService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/ai")
@CrossOrigin(origins = "*")
public class AiController {

    private final AiService aiService;

    public AiController(AiService aiService) {
        this.aiService = aiService;
    }

    @GetMapping("/du-bao/danh-sach")
    public ResponseEntity<List<Map<String, Object>>> getDuBaoList() {
        return ResponseEntity.ok(aiService.layDanhSachDuBaoRuiRo());
    }

    @GetMapping("/du-bao/nhan-vien/{idNhanVien}")
    public ResponseEntity<DuBaoNghiViecAi> getDuBaoByEmployee(@PathVariable Integer idNhanVien) {
        return aiService.layDuBaoTheoNhanVien(idNhanVien)
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }

    @PostMapping("/du-bao/kich-hoat/{idNhanVien}")
    public ResponseEntity<DuBaoNghiViecAi> triggerAiForEmployee(@PathVariable Integer idNhanVien) {
        DuBaoNghiViecAi result = aiService.goiAiDuBaoNhanVien(idNhanVien);
        return ResponseEntity.ok(result);
    }

    @PostMapping("/du-bao/dong-bo-toan-bo")
    public ResponseEntity<Map<String, Object>> syncAllEmployees() {
        int synced = aiService.dongBoDuBaoToanCongTy();
        Map<String, Object> res = new HashMap<>();
        res.put("status", "SUCCESS");
        res.put("totalSynced", synced);
        res.put("message", "Đã đồng bộ dự báo nguy cơ nghỉ việc từ Python AI Service cho toàn bộ nhân sự!");
        return ResponseEntity.ok(res);
    }

    // =========================================================================
    // 2. MÔ HÌNH GỢI Ý ĐÀO TẠO CÁ NHÂN HÓA (KNN)
    // =========================================================================
    @GetMapping("/training-recommendations/{idNhanVien}")
    public ResponseEntity<Map<String, Object>> getTrainingRecommendations(@PathVariable Integer idNhanVien) {
        return ResponseEntity.ok(aiService.layGoiYDaoTaoKnn(idNhanVien));
    }

    // =========================================================================
    // 3. MÔ HÌNH PHÁT HIỆN BẤT THƯỜNG & THIÊN VỊ (ISOLATION FOREST)
    // =========================================================================
    @GetMapping("/anomalies")
    public ResponseEntity<List<Map<String, Object>>> getAnomalies() {
        return ResponseEntity.ok(aiService.layDanhSachBatThuongIsolationForest());
    }

    // =========================================================================
    // 4. MÔ HÌNH PHÂN TÍCH CẢM XÚC PHẢN HỒI 360 ĐỘ (NLP)
    // =========================================================================
    @GetMapping("/sentiment/report")
    public ResponseEntity<Map<String, Object>> getSentimentMoraleReport() {
        return ResponseEntity.ok(aiService.layBaoCaoSucKhoeTinhThan());
    }

    @PostMapping("/sentiment/analyze")
    public ResponseEntity<Map<String, Object>> analyzeFeedbackComment(@RequestBody Map<String, String> body) {
        String text = body.getOrDefault("noiDung", "");
        String name = body.getOrDefault("hoTen", "Nhân viên");

        Map<String, Object> res = new HashMap<>();
        res.put("hoTen", name);
        res.put("noiDung", text);

        String textLower = text.toLowerCase();
        boolean hasNeg = textLower.contains("áp lực") || textLower.contains("quá tải") || textLower.contains("bất công") || textLower.contains("mệt mỏi");
        boolean hasPos = textLower.contains("tốt") || textLower.contains("hài lòng") || textLower.contains("tuyệt vời") || textLower.contains("nhiệt tình");

        if (hasNeg && !hasPos) {
            res.put("sacThai", "NEGATIVE");
            res.put("diemCamXuc", -0.7);
            res.put("danhGia", "Phản hồi có dấu hiệu bức xúc hoặc áp lực công việc quá tải.");
        } else if (hasPos && !hasNeg) {
            res.put("sacThai", "POSITIVE");
            res.put("diemCamXuc", 0.8);
            res.put("danhGia", "Phản hồi tích cực, nhân viên có mức độ gắn kết tốt với tổ chức.");
        } else {
            res.put("sacThai", "NEUTRAL");
            res.put("diemCamXuc", 0.0);
            res.put("danhGia", "Ý kiến đóng góp trung tính về quy trình nghiệp vụ.");
        }

        return ResponseEntity.ok(res);
    }

    // =========================================================================
    // 5. TRỢ LÝ ẢO CHATBOT TÍCH HỢP 4 MÔ HÌNH AI & DSS
    // =========================================================================
    @PostMapping("/chat")
    public ResponseEntity<Map<String, Object>> chatWithHrmAi(@RequestBody(required = false) Map<String, Object> body) {
        String message = "";
        Integer idNhanVien = null;
        boolean isExecutive = true;
        if (body != null) {
            message = (String) body.getOrDefault("message", "");
            if (body.containsKey("idNhanVien") && body.get("idNhanVien") != null) {
                try {
                    idNhanVien = Integer.parseInt(body.get("idNhanVien").toString());
                } catch (Exception ignored) {}
            }
            if (body.containsKey("isExecutive") && body.get("isExecutive") != null) {
                try {
                    isExecutive = Boolean.parseBoolean(body.get("isExecutive").toString());
                } catch (Exception ignored) {}
            }
        }
        return ResponseEntity.ok(aiService.xuLyChatHrmAi(message, idNhanVien, isExecutive));
    }
}
