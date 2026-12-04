class DssResult {
  final int? idNhanVien;
  final String? hoTen;
  final int? idPhieuDanhGia;
  final double tongDiemKpi;
  final double tongDiemNangLuc;
  final double diemDanhGiaChung;
  final String viTri9Box;
  final String deXuat;
  final String? ngayTinhToan;

  DssResult({
    this.idNhanVien,
    this.hoTen,
    this.idPhieuDanhGia,
    required this.tongDiemKpi,
    required this.tongDiemNangLuc,
    required this.diemDanhGiaChung,
    required this.viTri9Box,
    required this.deXuat,
    this.ngayTinhToan,
  });

  factory DssResult.fromJson(Map<String, dynamic> json) {
    return DssResult(
      idNhanVien: json['idNhanVien'] as int?,
      hoTen: json['hoTen'] as String?,
      idPhieuDanhGia: json['idPhieuDanhGia'] as int?,
      tongDiemKpi: (json['tongDiemKpi'] as num?)?.toDouble() ?? 0.0,
      tongDiemNangLuc: (json['tongDiemNangLuc'] as num?)?.toDouble() ?? 0.0,
      diemDanhGiaChung: (json['diemDanhGiaChung'] as num?)?.toDouble() ?? 0.0,
      viTri9Box: json['viTri9Box'] as String? ?? 'Chưa xếp loại',
      deXuat: json['deXuat'] as String? ?? 'Chưa có khuyến nghị chính sách.',
      ngayTinhToan: json['ngayTinhToan']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'idNhanVien': idNhanVien,
      'hoTen': hoTen,
      'idPhieuDanhGia': idPhieuDanhGia,
      'tongDiemKpi': tongDiemKpi,
      'tongDiemNangLuc': tongDiemNangLuc,
      'diemDanhGiaChung': diemDanhGiaChung,
      'viTri9Box': viTri9Box,
      'deXuat': deXuat,
      'ngayTinhToan': ngayTinhToan,
    };
  }

  bool get isStar => viTri9Box.contains('Star') || viTri9Box.contains('Ngôi sao');
  bool get isHighPotential => viTri9Box.contains('High Potential') || viTri9Box.contains('Tiềm năng cao');
  bool get isCore => viTri9Box.contains('Core') || viTri9Box.contains('Trụ cột') || viTri9Box.contains('High Performer');
  bool get isUnderperformer => viTri9Box.contains('Risk') || viTri9Box.contains('Dilemma') || viTri9Box.contains('cải thiện');
}
