package com.hrm.kpi_dss.controller;

import com.hrm.kpi_dss.entity.*;
import com.hrm.kpi_dss.service.KpiService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/kpi")
@CrossOrigin(origins = "*")
public class KpiController {

    private final KpiService kpiService;

    public KpiController(KpiService kpiService) {
        this.kpiService = kpiService;
    }

    @GetMapping("/ky-danh-gia")
    public ResponseEntity<List<KyDanhGia>> getKyDanhGia() {
        return ResponseEntity.ok(kpiService.layTatCaKyDanhGia());
    }

    @PostMapping("/ky-danh-gia")
    public ResponseEntity<KyDanhGia> createKyDanhGia(@RequestBody KyDanhGia kyDanhGia) {
        return ResponseEntity.ok(kpiService.taoKyDanhGia(kyDanhGia));
    }

    @GetMapping("/tieu-chi")
    public ResponseEntity<List<TieuChiKpi>> getTieuChiKpi() {
        return ResponseEntity.ok(kpiService.layTatCaTieuChiKpi());
    }

    @GetMapping("/khung-nang-luc/{idChucVu}")
    public ResponseEntity<List<KhungNangLuc>> getKhungNangLuc(@PathVariable Integer idChucVu) {
        return ResponseEntity.ok(kpiService.layKhungNangLucTheoChucVu(idChucVu));
    }

    @GetMapping("/phieu-danh-gia/nhan-vien/{idNhanVien}")
    public ResponseEntity<List<PhieuDanhGia>> getPhieuByEmployee(@PathVariable Integer idNhanVien) {
        return ResponseEntity.ok(kpiService.layPhieuDanhGiaTheoNhanVien(idNhanVien));
    }

    @GetMapping("/phieu-danh-gia/quan-ly/{idNguoiDanhGia}")
    public ResponseEntity<List<Map<String, Object>>> getPhieuByManager(@PathVariable Integer idNguoiDanhGia) {
        return ResponseEntity.ok(kpiService.layDanhSachPhieuTheoNguoiDanhGia(idNguoiDanhGia));
    }

    @GetMapping("/phieu-danh-gia/tat-ca")
    public ResponseEntity<List<Map<String, Object>>> getAllPhieu() {
        return ResponseEntity.ok(kpiService.layTatCaPhieuDanhGia());
    }

    @GetMapping("/phieu-danh-gia/{idPhieuDanhGia}")
    public ResponseEntity<Map<String, Object>> getPhieuDetail(@PathVariable Integer idPhieuDanhGia) {
        return ResponseEntity.ok(kpiService.layChiTietPhieu(idPhieuDanhGia));
    }

    @PostMapping("/phieu-danh-gia/khoi-tao")
    public ResponseEntity<PhieuDanhGia> createPhieu(@RequestParam Integer idKyDanhGia,
                                                     @RequestParam Integer idNhanVien,
                                                     @RequestParam Integer idNguoiDanhGia) {
        PhieuDanhGia phieu = kpiService.taoPhieuDanhGia(idKyDanhGia, idNhanVien, idNguoiDanhGia);
        return ResponseEntity.ok(phieu);
    }

    @PostMapping("/phat-hanh-phieu-hang-loat")
    public ResponseEntity<Map<String, Object>> phatHanhPhieuHangLoat(@RequestBody Map<String, Object> req) {
        Integer idKyDanhGia = req.get("idKyDanhGia") != null ? ((Number) req.get("idKyDanhGia")).intValue() : null;
        Integer idPhongBan = req.get("idPhongBan") != null ? ((Number) req.get("idPhongBan")).intValue() : null;
        Integer idNguoiTao = req.get("idNguoiTao") != null ? ((Number) req.get("idNguoiTao")).intValue() : 1;

        if (idKyDanhGia == null) {
            return ResponseEntity.badRequest().body(Map.of("error", "idKyDanhGia là bắt buộc"));
        }

        Map<String, Object> res = kpiService.phatHanhPhieuHangLoat(idKyDanhGia, idPhongBan, idNguoiTao);
        return ResponseEntity.ok(res);
    }

    @PostMapping("/phieu-danh-gia/{idPhieu}/nhan-vien-nop")
    @SuppressWarnings("unchecked")
    public ResponseEntity<PhieuDanhGia> nhanVienNopPhieu(@PathVariable Integer idPhieu,
                                                          @RequestBody Map<String, Object> req) {
        List<Map<String, Object>> danhSachDiem = (List<Map<String, Object>>) req.get("danhSachDiem");
        String nhanXet = req.get("nhanXetChung") != null ? req.get("nhanXetChung").toString() : "";
        PhieuDanhGia phieu = kpiService.nhanVienNopPhieu(idPhieu, danhSachDiem, nhanXet);
        return ResponseEntity.ok(phieu);
    }

    @PostMapping("/phieu-danh-gia/{idPhieu}/quan-ly-duyet")
    @SuppressWarnings("unchecked")
    public ResponseEntity<Map<String, Object>> quanLyDuyetPhieu(@PathVariable Integer idPhieu,
                                                                 @RequestBody Map<String, Object> req) {
        List<Map<String, Object>> danhSachDiem = (List<Map<String, Object>>) req.get("danhSachDiem");
        String nhanXet = req.get("nhanXetQuanLy") != null ? req.get("nhanXetQuanLy").toString() : "";
        Map<String, Object> res = kpiService.quanLyChamPhieuVaDuyet(idPhieu, danhSachDiem, nhanXet);
        return ResponseEntity.ok(res);
    }
}
