class AiRisk {
  final int? idDuBao;
  final int idNhanVien;
  final double tyLeRuiRo;
  final String mucDoCanhBao;
  final String nguyenNhanChinh;
  final String? ngayDuBao;

  AiRisk({
    this.idDuBao,
    required this.idNhanVien,
    required this.tyLeRuiRo,
    required this.mucDoCanhBao,
    required this.nguyenNhanChinh,
    this.ngayDuBao,
  });

  factory AiRisk.fromJson(Map<String, dynamic> json) {
    return AiRisk(
      idDuBao: json['idDuBao'] as int?,
      idNhanVien: json['idNhanVien'] as int? ?? 0,
      tyLeRuiRo: (json['tyLeRuiRo'] as num?)?.toDouble() ?? 0.0,
      mucDoCanhBao: (json['mucDoCanhBao'] as String? ?? 'LOW').toUpperCase(),
      nguyenNhanChinh: json['nguyenNhanChinh'] as String? ?? 'Chỉ số bình thường',
      ngayDuBao: json['ngayDuBao']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'idDuBao': idDuBao,
      'idNhanVien': idNhanVien,
      'tyLeRuiRo': tyLeRuiRo,
      'mucDoCanhBao': mucDoCanhBao,
      'nguyenNhanChinh': nguyenNhanChinh,
      'ngayDuBao': ngayDuBao,
    };
  }

  bool get isHighRisk => mucDoCanhBao == 'HIGH' || mucDoCanhBao == 'CAO';
  bool get isMediumRisk => mucDoCanhBao == 'MEDIUM' || mucDoCanhBao == 'TRUNG BÌNH';
  bool get isLowRisk => !isHighRisk && !isMediumRisk;
}
