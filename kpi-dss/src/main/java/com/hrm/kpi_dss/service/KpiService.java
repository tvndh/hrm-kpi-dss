package com.hrm.kpi_dss.service;

import com.hrm.kpi_dss.entity.*;
import com.hrm.kpi_dss.repository.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.*;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class KpiService {

    private final KyDanhGiaRepository kyDanhGiaRepository;
    private final TieuChiKpiRepository tieuChiKpiRepository;
    private final KhungNangLucRepository khungNangLucRepository;
    private final PhieuDanhGiaRepository phieuDanhGiaRepository;
    private final ChiTietDanhGiaRepository chiTietDanhGiaRepository;
    private final NhanVienRepository nhanVienRepository;
    private final PhongBanRepository phongBanRepository;
    private final ChucVuRepository chucVuRepository;
    private final DssService dssService;

    public KpiService(KyDanhGiaRepository kyDanhGiaRepository,
                      TieuChiKpiRepository tieuChiKpiRepository,
                      KhungNangLucRepository khungNangLucRepository,
                      PhieuDanhGiaRepository phieuDanhGiaRepository,
                      ChiTietDanhGiaRepository chiTietDanhGiaRepository,
                      NhanVienRepository nhanVienRepository,
                      PhongBanRepository phongBanRepository,
                      ChucVuRepository chucVuRepository,
                      DssService dssService) {
        this.kyDanhGiaRepository = kyDanhGiaRepository;
        this.tieuChiKpiRepository = tieuChiKpiRepository;
        this.khungNangLucRepository = khungNangLucRepository;
        this.phieuDanhGiaRepository = phieuDanhGiaRepository;
        this.chiTietDanhGiaRepository = chiTietDanhGiaRepository;
        this.nhanVienRepository = nhanVienRepository;
        this.phongBanRepository = phongBanRepository;
        this.chucVuRepository = chucVuRepository;
        this.dssService = dssService;
    }

    public List<KyDanhGia> layTatCaKyDanhGia() {
        return kyDanhGiaRepository.findAll();
    }

    public KyDanhGia taoKyDanhGia(KyDanhGia kyDanhGia) {
        if (kyDanhGia.getTrangThai() == null || kyDanhGia.getTrangThai().isEmpty()) {
            kyDanhGia.setTrangThai("ACTIVE");
        }
        return kyDanhGiaRepository.save(kyDanhGia);
    }

    public List<TieuChiKpi> layTatCaTieuChiKpi() {
        return tieuChiKpiRepository.findAll();
    }

    public List<KhungNangLuc> layKhungNangLucTheoChucVu(Integer idChucVu) {
        return khungNangLucRepository.findByIdChucVu(idChucVu);
    }

    public List<PhieuDanhGia> layPhieuDanhGiaTheoNhanVien(Integer idNhanVien) {
        return phieuDanhGiaRepository.findByIdNhanVien(idNhanVien);
    }

    public List<Map<String, Object>> layDanhSachPhieuTheoNguoiDanhGia(Integer idNguoiDanhGia) {
        List<PhieuDanhGia> phieus;
        // Nếu là Giám đốc (ID = 1 hoặc admin), lấy toàn bộ danh sách để giám sát
        if (idNguoiDanhGia != null && (idNguoiDanhGia == 1 || idNguoiDanhGia == 999)) {
            phieus = phieuDanhGiaRepository.findAll();
        } else {
            phieus = phieuDanhGiaRepository.findByIdNguoiDanhGia(idNguoiDanhGia);
            if (phieus == null || phieus.isEmpty()) {
                // Nếu Trưởng phòng (ID 18) chưa có phiếu gán trực tiếp, lấy toàn bộ phiếu của phòng ban 1 (Khối CNTT)
                List<Integer> empIds = nhanVienRepository.findByIdPhongBan(1)
                        .stream().map(NhanVien::getIdNhanVien).toList();
                phieus = phieuDanhGiaRepository.findAll().stream()
                        .filter(p -> empIds.contains(p.getIdNhanVien()))
                        .toList();
            }
        }

        Map<Integer, NhanVien> nvMap = nhanVienRepository.findAll().stream()
                .collect(Collectors.toMap(NhanVien::getIdNhanVien, Function.identity(), (a, b) -> a));
        Map<Integer, PhongBan> pbMap = phongBanRepository.findAll().stream()
                .collect(Collectors.toMap(PhongBan::getIdPhongBan, Function.identity(), (a, b) -> a));
        Map<Integer, KyDanhGia> kyMap = kyDanhGiaRepository.findAll().stream()
                .collect(Collectors.toMap(KyDanhGia::getIdKyDanhGia, Function.identity(), (a, b) -> a));

        List<Map<String, Object>> res = new ArrayList<>();
        for (PhieuDanhGia p : phieus) {
            Map<String, Object> row = new HashMap<>();
            row.put("idPhieuDanhGia", p.getIdPhieuDanhGia());
            row.put("idKyDanhGia", p.getIdKyDanhGia());
            row.put("idNhanVien", p.getIdNhanVien());
            row.put("idNguoiDanhGia", p.getIdNguoiDanhGia());
            row.put("trangThai", p.getTrangThai());
            row.put("ngayTao", p.getNgayTao());

            KyDanhGia ky = kyMap.get(p.getIdKyDanhGia());
            row.put("tenKyDanhGia", ky != null ? ky.getTenKyDanhGia() : "Kỳ #" + p.getIdKyDanhGia());

            NhanVien nv = nvMap.get(p.getIdNhanVien());
            if (nv != null) {
                row.put("hoTen", nv.getHoTen());
                row.put("email", nv.getEmail());
                row.put("thamNienChiTiet", nv.getThamNienChiTiet());
                PhongBan pb = pbMap.get(nv.getIdPhongBan());
                row.put("tenPhongBan", pb != null ? pb.getTenPhongBan() : "N/A");
            } else {
                row.put("hoTen", "NV #" + p.getIdNhanVien());
                row.put("tenPhongBan", "N/A");
            }
            res.add(row);
        }
        return res;
    }

    public List<Map<String, Object>> layTatCaPhieuDanhGia() {
        return layDanhSachPhieuTheoNguoiDanhGia(1);
    }

    public Map<String, Object> layChiTietPhieu(Integer idPhieuDanhGia) {
        PhieuDanhGia phieu = phieuDanhGiaRepository.findById(idPhieuDanhGia)
                .orElseThrow(() -> new RuntimeException("Không tìm thấy phiếu ID: " + idPhieuDanhGia));

        List<ChiTietDanhGia> chiTiets = chiTietDanhGiaRepository.findByIdPhieuDanhGia(idPhieuDanhGia);
        NhanVien nv = nhanVienRepository.findById(phieu.getIdNhanVien()).orElse(null);
        KyDanhGia ky = kyDanhGiaRepository.findById(phieu.getIdKyDanhGia()).orElse(null);

        Map<Integer, TieuChiKpi> tcMap = tieuChiKpiRepository.findAll().stream()
                .collect(Collectors.toMap(TieuChiKpi::getIdTieuChi, Function.identity(), (a, b) -> a));
        Map<Integer, KhungNangLuc> nlMap = khungNangLucRepository.findAll().stream()
                .collect(Collectors.toMap(KhungNangLuc::getIdNangLuc, Function.identity(), (a, b) -> a));

        List<Map<String, Object>> enrichedList = new ArrayList<>();
        for (ChiTietDanhGia ct : chiTiets) {
            Map<String, Object> item = new HashMap<>();
            item.put("idChiTiet", ct.getIdChiTiet());
            item.put("idPhieuDanhGia", ct.getIdPhieuDanhGia());
            item.put("idTieuChi", ct.getIdTieuChi());
            item.put("idNangLuc", ct.getIdNangLuc());
            item.put("trongSo", ct.getTrongSo());
            item.put("chiTieuGiao", ct.getChiTieuGiao());
            item.put("ketQuaThucTe", ct.getKetQuaThucTe());
            item.put("diemTuCham", ct.getDiemTuCham());
            item.put("nhanXetTuCham", ct.getNhanXetTuCham());
            item.put("diemQuanLyCham", ct.getDiemQuanLyCham());
            item.put("nhanXetQuanLy", ct.getNhanXetQuanLy());
            item.put("diemTongKet", ct.getDiemTongKet());

            if (ct.getIdTieuChi() != null) {
                TieuChiKpi tc = tcMap.get(ct.getIdTieuChi());
                item.put("tenTieuChi", tc != null ? tc.getTenTieuChi() : "KPI #" + ct.getIdTieuChi());
                item.put("loai", "KPI");
                item.put("donViTinh", tc != null ? tc.getDonViTinh() : "%");
                item.put("moTa", tc != null ? tc.getMoTa() : "");
            } else if (ct.getIdNangLuc() != null) {
                KhungNangLuc nl = nlMap.get(ct.getIdNangLuc());
                item.put("tenTieuChi", nl != null ? nl.getTenNangLuc() : "Năng lực #" + ct.getIdNangLuc());
                item.put("loai", "NĂNG LỰC");
                item.put("donViTinh", "Điểm (1-5)");
                item.put("moTa", nl != null ? nl.getLoaiNangLuc() : "");
            } else {
                item.put("tenTieuChi", "Tiêu chí chung");
                item.put("loai", "KHÁC");
                item.put("donViTinh", "Điểm");
                item.put("moTa", "");
            }
            enrichedList.add(item);
        }

        Map<String, Object> result = new HashMap<>();
        result.put("phieu", phieu);
        result.put("nhanVien", nv);
        result.put("kyDanhGia", ky);
        result.put("danhSachTieuChi", enrichedList);
        return result;
    }

    /**
     * Khởi tạo phiếu đánh giá kèm theo bộ tiêu chí KPI & khung năng lực cho nhân viên
     */
    @Transactional
    public PhieuDanhGia taoPhieuDanhGia(Integer idKyDanhGia, Integer idNhanVien, Integer idNguoiDanhGia) {
        Optional<PhieuDanhGia> exist = phieuDanhGiaRepository.findByIdKyDanhGiaAndIdNhanVien(idKyDanhGia, idNhanVien);
        if (exist.isPresent()) {
            return exist.get();
        }

        NhanVien nv = nhanVienRepository.findById(idNhanVien)
                .orElseThrow(() -> new RuntimeException("Nhân viên không tồn tại ID: " + idNhanVien));

        PhieuDanhGia phieu = new PhieuDanhGia();
        phieu.setIdKyDanhGia(idKyDanhGia);
        phieu.setIdNhanVien(idNhanVien);
        phieu.setIdNguoiDanhGia(idNguoiDanhGia);
        phieu.setTrangThai("DRAFT");
        phieu.setNgayTao(LocalDateTime.now());
        PhieuDanhGia savedPhieu = phieuDanhGiaRepository.save(phieu);

        // Nạp tiêu chí KPI chung
        List<TieuChiKpi> kpis = tieuChiKpiRepository.findAll();
        for (TieuChiKpi k : kpis) {
            ChiTietDanhGia ct = new ChiTietDanhGia();
            ct.setIdPhieuDanhGia(savedPhieu.getIdPhieuDanhGia());
            ct.setIdTieuChi(k.getIdTieuChi());
            ct.setTrongSo(BigDecimal.valueOf(1.0));
            ct.setChiTieuGiao(k.getChiTieuMucTieu());
            chiTietDanhGiaRepository.save(ct);
        }

        // Nạp khung năng lực theo chức vụ của nhân viên
        List<KhungNangLuc> nangLucs = khungNangLucRepository.findByIdChucVu(nv.getIdChucVu());
        for (KhungNangLuc nl : nangLucs) {
            ChiTietDanhGia ct = new ChiTietDanhGia();
            ct.setIdPhieuDanhGia(savedPhieu.getIdPhieuDanhGia());
            ct.setIdNangLuc(nl.getIdNangLuc());
            ct.setTrongSo(BigDecimal.valueOf(1.0));
            ct.setChiTieuGiao(nl.getDiemChuan());
            chiTietDanhGiaRepository.save(ct);
        }

        return savedPhieu;
    }

    /**
     * Giám đốc phát hành phiếu tự đánh giá hàng loạt cho nhân viên.
     * Người chấm đánh giá là Quản lý/Trưởng phòng phụ trách trực tiếp nhân viên đó.
     */
    @Transactional
    public Map<String, Object> phatHanhPhieuHangLoat(Integer idKyDanhGia, Integer idPhongBan, Integer idNguoiTao) {
        List<NhanVien> danhSachNv;
        if (idPhongBan != null && idPhongBan > 0) {
            danhSachNv = nhanVienRepository.findByIdPhongBan(idPhongBan);
        } else {
            danhSachNv = nhanVienRepository.findAll();
        }

        Map<Integer, PhongBan> pbMap = phongBanRepository.findAll().stream()
                .collect(Collectors.toMap(PhongBan::getIdPhongBan, Function.identity(), (a, b) -> a));

        int soLuongMoi = 0;
        int soLuongDaCo = 0;
        Integer defaultAdminId = (idNguoiTao != null && idNguoiTao > 0) ? idNguoiTao : 1;

        for (NhanVien nv : danhSachNv) {
            if (nv.getTrangThaiHoatDong() != null && !nv.getTrangThaiHoatDong()) {
                continue; // Bỏ qua nhân viên đã nghỉ việc
            }

            Optional<PhieuDanhGia> exist = phieuDanhGiaRepository.findByIdKyDanhGiaAndIdNhanVien(idKyDanhGia, nv.getIdNhanVien());
            if (exist.isPresent()) {
                soLuongDaCo++;
                continue;
            }

            // Xác định người chấm: Trưởng phòng của nhân viên đó.
            // Nếu nhân viên chính là Trưởng phòng, người chấm sẽ là Giám đốc (BOD/Admin).
            PhongBan pb = pbMap.get(nv.getIdPhongBan());
            Integer nguoiChamId = defaultAdminId;
            if (pb != null && pb.getIdTruongPhong() != null) {
                if (!pb.getIdTruongPhong().equals(nv.getIdNhanVien())) {
                    nguoiChamId = pb.getIdTruongPhong();
                }
            }

            taoPhieuDanhGia(idKyDanhGia, nv.getIdNhanVien(), nguoiChamId);
            soLuongMoi++;
        }

        Map<String, Object> res = new HashMap<>();
        res.put("success", true);
        res.put("soLuongTaoMoi", soLuongMoi);
        res.put("soLuongDaTonTai", soLuongDaCo);
        res.put("tongSoNhanVien", danhSachNv.size());
        return res;
    }

    /**
     * Nhân viên nộp phiếu tự đánh giá
     */
    @Transactional
    public PhieuDanhGia nhanVienNopPhieu(Integer idPhieu, List<Map<String, Object>> danhSachDiem, String nhanXetChung) {
        PhieuDanhGia phieu = phieuDanhGiaRepository.findById(idPhieu)
                .orElseThrow(() -> new RuntimeException("Không tìm thấy phiếu ID: " + idPhieu));

        if (danhSachDiem != null) {
            for (Map<String, Object> item : danhSachDiem) {
                Integer idChiTiet = item.get("idChiTiet") != null ? ((Number) item.get("idChiTiet")).intValue() : null;
                if (idChiTiet == null) continue;

                chiTietDanhGiaRepository.findById(idChiTiet).ifPresent(ct -> {
                    if (item.get("diemTuCham") != null) {
                        ct.setDiemTuCham(new BigDecimal(item.get("diemTuCham").toString()));
                    }
                    if (item.get("nhanXetTuCham") != null) {
                        ct.setNhanXetTuCham(item.get("nhanXetTuCham").toString());
                    }
                    if (item.get("ketQuaThucTe") != null) {
                        ct.setKetQuaThucTe(new BigDecimal(item.get("ketQuaThucTe").toString()));
                    }
                    chiTietDanhGiaRepository.save(ct);
                });
            }
        }

        phieu.setTrangThai("SELF_SUBMITTED");
        return phieuDanhGiaRepository.save(phieu);
    }

    /**
     * Quản lý chấm phiếu đánh giá nhân viên và phê duyệt, kích hoạt tính toán DSS & Ma trận 9-Box
     */
    @Transactional
    public Map<String, Object> quanLyChamPhieuVaDuyet(Integer idPhieu, List<Map<String, Object>> danhSachDiem, String nhanXetQuanLy) {
        PhieuDanhGia phieu = phieuDanhGiaRepository.findById(idPhieu)
                .orElseThrow(() -> new RuntimeException("Không tìm thấy phiếu ID: " + idPhieu));

        if (danhSachDiem != null) {
            for (Map<String, Object> item : danhSachDiem) {
                Integer idChiTiet = item.get("idChiTiet") != null ? ((Number) item.get("idChiTiet")).intValue() : null;
                if (idChiTiet == null) continue;

                chiTietDanhGiaRepository.findById(idChiTiet).ifPresent(ct -> {
                    if (item.get("diemQuanLyCham") != null) {
                        BigDecimal diem = new BigDecimal(item.get("diemQuanLyCham").toString());
                        ct.setDiemQuanLyCham(diem);
                        ct.setDiemTongKet(diem); // Điểm tổng kết mặc định chốt theo Quản lý
                    }
                    if (item.get("nhanXetQuanLy") != null) {
                        ct.setNhanXetQuanLy(item.get("nhanXetQuanLy").toString());
                    }
                    chiTietDanhGiaRepository.save(ct);
                });
            }
        }

        // Cập nhật trạng thái và gọi DSS Engine tính toán
        phieu.setTrangThai("MANAGER_APPROVED");
        phieuDanhGiaRepository.save(phieu);

        // Kích hoạt DSS Engine tính toán 9-Box và đề xuất
        KetQuaDss ketQuaDss = dssService.tinhToanVaRaQuyetDinhDss(idPhieu);

        Map<String, Object> res = new HashMap<>();
        res.put("success", true);
        res.put("phieu", phieuDanhGiaRepository.findById(idPhieu).orElse(phieu));
        res.put("ketQuaDss", ketQuaDss);
        return res;
    }
}
