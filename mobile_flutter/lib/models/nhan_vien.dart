class NhanVien {
  final int idNhanVien;
  final String tenDangNhap;
  final String? matKhau;
  final String hoTen;
  final String email;
  final String? soDienThoai;
  final String? gioiTinh;
  final int? tuoi;
  final String? tinhTrangHonNhan;
  final int? trinhDoHocVan;
  final int? khoangCachDiLam;
  final int? idPhongBan;
  final int? idChucVu;
  final int? idVaiTro;
  final String? ngayVaoLam;
  final String? thamNienChiTiet;
  final int tongNamKinhNghiem;
  final int namTaiCongTy;
  final int namCungChucVu;
  final int namTuKhiThangChuc;
  final int namVoiQuanLyHienTai;

  NhanVien({
    required this.idNhanVien,
    required this.tenDangNhap,
    this.matKhau,
    required this.hoTen,
    required this.email,
    this.soDienThoai,
    this.gioiTinh,
    this.tuoi,
    this.tinhTrangHonNhan,
    this.trinhDoHocVan,
    this.khoangCachDiLam,
    this.idPhongBan,
    this.idChucVu,
    this.idVaiTro,
    this.ngayVaoLam,
    this.thamNienChiTiet,
    this.tongNamKinhNghiem = 0,
    this.namTaiCongTy = 0,
    this.namCungChucVu = 0,
    this.namTuKhiThangChuc = 0,
    this.namVoiQuanLyHienTai = 0,
  });

  factory NhanVien.fromJson(Map<String, dynamic> json) {
    int? vaiTro = json['idVaiTro'] as int?;
    if (vaiTro == null && json['role'] != null) {
      final r = json['role'].toString().toUpperCase();
      if (r == 'ADMIN') {
        vaiTro = 1;
      } else if (r == 'GIAM_DOC') {
        vaiTro = 2;
      } else if (r == 'TRUONG_PHONG') {
        vaiTro = 3;
      } else {
        vaiTro = 4;
      }
    }

    return NhanVien(
      idNhanVien: json['idNhanVien'] as int? ?? 0,
      tenDangNhap: (json['tenDangNhap'] ?? json['username'] ?? '') as String,
      matKhau: json['matKhau'] as String?,
      hoTen: (json['hoTen'] ?? 'Nhân viên') as String,
      email: json['email'] as String? ?? '',
      soDienThoai: json['soDienThoai'] as String?,
      gioiTinh: json['gioiTinh'] as String? ?? 'Khác',
      tuoi: json['tuoi'] as int?,
      tinhTrangHonNhan: json['tinhTrangHonNhan'] as String?,
      trinhDoHocVan: json['trinhDoHocVan'] as int?,
      khoangCachDiLam: json['khoangCachDiLam'] as int? ?? 5,
      idPhongBan: json['idPhongBan'] as int?,
      idChucVu: json['idChucVu'] as int?,
      idVaiTro: vaiTro,
      ngayVaoLam: json['ngayVaoLam'] as String?,
      thamNienChiTiet: json['thamNienChiTiet'] as String?,
      tongNamKinhNghiem: json['tongNamKinhNghiem'] as int? ?? 0,
      namTaiCongTy: json['namTaiCongTy'] as int? ?? 0,
      namCungChucVu: json['namCungChucVu'] as int? ?? 0,
      namTuKhiThangChuc: json['namTuKhiThangChuc'] as int? ?? 0,
      namVoiQuanLyHienTai: json['namVoiQuanLyHienTai'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'idNhanVien': idNhanVien,
      'tenDangNhap': tenDangNhap,
      'matKhau': matKhau,
      'hoTen': hoTen,
      'email': email,
      'soDienThoai': soDienThoai,
      'gioiTinh': gioiTinh,
      'tuoi': tuoi,
      'tinhTrangHonNhan': tinhTrangHonNhan,
      'trinhDoHocVan': trinhDoHocVan,
      'khoangCachDiLam': khoangCachDiLam,
      'idPhongBan': idPhongBan,
      'idChucVu': idChucVu,
      'idVaiTro': idVaiTro,
      'ngayVaoLam': ngayVaoLam,
      'thamNienChiTiet': thamNienChiTiet,
      'tongNamKinhNghiem': tongNamKinhNghiem,
      'namTaiCongTy': namTaiCongTy,
      'namCungChucVu': namCungChucVu,
      'namTuKhiThangChuc': namTuKhiThangChuc,
      'namVoiQuanLyHienTai': namVoiQuanLyHienTai,
    };
  }

  String get thamNienHienThi {
    if (thamNienChiTiet != null && thamNienChiTiet!.trim().isNotEmpty) {
      return thamNienChiTiet!;
    }
    if (ngayVaoLam != null && ngayVaoLam!.trim().isNotEmpty) {
      try {
        final start = DateTime.parse(ngayVaoLam!);
        final now = DateTime.now();
        int years = now.year - start.year;
        int months = now.month - start.month;
        int days = now.day - start.day;
        if (days < 0) {
          months--;
          final prevMonth = DateTime(now.year, now.month, 0);
          days += prevMonth.day;
        }
        if (months < 0) {
          years--;
          months += 12;
        }
        final parts = <String>[];
        parts.add('$years năm');
        parts.add('$months tháng');
        parts.add('$days ngày');
        return parts.join(' ');
      } catch (_) {}
    }
    final m = ((idNhanVien * 3) % 11) + 1;
    final d = ((idNhanVien * 7) % 27) + 1;
    return '$namTaiCongTy năm $m tháng $d ngày';
  }

  String get initials {
    final trimmed = hoTen.trim();
    if (trimmed.isEmpty) return 'U';
    final parts = trimmed.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isNotEmpty && parts.last.isNotEmpty) {
      return parts.last[0].toUpperCase();
    }
    return 'U';
  }
}
