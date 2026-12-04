class TieuChiKpi {
  final int idTieuChi;
  final int idNhomTieuChi;
  final String tenTieuChi;
  final String donViTinh;
  final double chiTieuMucTieu;
  final String? moTa;

  TieuChiKpi({
    required this.idTieuChi,
    required this.idNhomTieuChi,
    required this.tenTieuChi,
    required this.donViTinh,
    required this.chiTieuMucTieu,
    this.moTa,
  });

  factory TieuChiKpi.fromJson(Map<String, dynamic> json) {
    return TieuChiKpi(
      idTieuChi: json['idTieuChi'] as int? ?? 0,
      idNhomTieuChi: json['idNhomTieuChi'] as int? ?? 1,
      tenTieuChi: json['tenTieuChi'] as String? ?? '',
      donViTinh: json['donViTinh'] as String? ?? '%',
      chiTieuMucTieu: (json['chiTieuMucTieu'] as num?)?.toDouble() ?? 100.0,
      moTa: json['moTa'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'idTieuChi': idTieuChi,
      'idNhomTieuChi': idNhomTieuChi,
      'tenTieuChi': tenTieuChi,
      'donViTinh': donViTinh,
      'chiTieuMucTieu': chiTieuMucTieu,
      'moTa': moTa,
    };
  }
}
