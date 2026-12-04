import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/dss_result.dart';
import '../models/nhan_vien.dart';

/// Dịch vụ tạo và xem trước/lưu/chia sẻ báo cáo PDF chuẩn A4 tiếng Việt cho toàn bộ vai trò.
class PdfReportService {
  static Future<_PdfAssets> _loadAssets() async {
    final regularData = await rootBundle.load('assets/fonts/arial.ttf');
    final boldData = await rootBundle.load('assets/fonts/arialbd.ttf');
    final regular = pw.Font.ttf(regularData);
    final bold = pw.Font.ttf(boldData);

    pw.MemoryImage? logo;
    try {
      final logoBytes = await rootBundle.load('assets/images/logo.png');
      logo = pw.MemoryImage(logoBytes.buffer.asUint8List());
    } catch (_) {
      logo = null;
    }

    return _PdfAssets(regular: regular, bold: bold, logo: logo);
  }

  static Future<void> _presentPdf(
    BuildContext context,
    String fileName,
    Future<Uint8List> Function() buildBytes,
  ) async {
    try {
      await Printing.layoutPdf(
        name: fileName,
        onLayout: (_) => buildBytes(),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Không thể xuất PDF: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  static Future<void> previewExistingPdfBytes(
    BuildContext context, {
    required Uint8List bytes,
    required String fileName,
  }) async {
    await _presentPdf(context, fileName, () async => bytes);
  }

  /// 1. Xuất Phiếu Kết Quả Đánh Giá Cá Nhân (KPI 60% - ASK 40% - 9-Box DSS) - Dành cho mọi vai trò
  static Future<void> exportPersonalDssPdf({
    required BuildContext context,
    required NhanVien user,
    required DssResult dss,
  }) async {
    await _presentPdf(context, 'Phieu_Danh_Gia_DSS_${user.tenDangNhap}.pdf', () async {
      final assets = await _loadAssets();
      final doc = pw.Document(
        theme: pw.ThemeData.withFont(base: assets.regular, bold: assets.bold),
      );

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(28),
          build: (ctx) => [
            _buildHeader(
              assets: assets,
              title: 'PHIẾU KẾT QUẢ ĐÁNH GIÁ HIỆU SUẤT & NĂNG LỰC (DSS)',
              subtitle: 'Hệ thống HRM KPI DSS • Mô hình KPI (60%) + ASK (40%) + Ma trận 9-Box',
              exporter: '${user.hoTen} (${user.tenDangNhap})',
            ),
            pw.SizedBox(height: 14),
            _infoBox(assets, [
              ['Họ và tên:', user.hoTen],
              ['Tài khoản / Email:', '${user.tenDangNhap} • ${user.email}'],
              ['Thâm niên công tác:', user.thamNienHienThi],
              ['Kinh nghiệm:', '${user.tongNamKinhNghiem} năm'],
            ]),
            pw.SizedBox(height: 14),
            pw.Text(
              'KẾT QUẢ CHẤM ĐIỂM & XẾP HẠNG NHÂN TÀI',
              style: pw.TextStyle(font: assets.bold, fontSize: 12, color: PdfColors.blue900),
            ),
            pw.SizedBox(height: 6),
            _buildTable(
              assets: assets,
              headers: ['Thành phần đánh giá', 'Trọng số', 'Điểm số', 'Ghi chú'],
              rows: [
                ['Hiệu suất công việc (KPI)', '60%', '${dss.tongDiemKpi.toStringAsFixed(2)} / 5.0', 'Đã khóa kỷ luật IoT'],
                ['Khung năng lực (ASK)', '40%', '${dss.tongDiemNangLuc.toStringAsFixed(2)} / 5.0', 'Knowledge • Skill • Attitude'],
                ['Tổng điểm tổng hợp (DSS)', '100%', '${dss.diemDanhGiaChung.toStringAsFixed(2)} / 5.0', 'S = 0.6*KPI + 0.4*ASK'],
              ],
            ),
            pw.SizedBox(height: 14),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.blue50,
                border: pw.Border.all(color: PdfColors.blue300),
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Vị trí Ma trận 9-Box: ${dss.viTri9Box}',
                    style: pw.TextStyle(font: assets.bold, fontSize: 12, color: PdfColors.blue900),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    'Đề xuất chính sách nhân tài (DSS): ${dss.deXuat}',
                    style: pw.TextStyle(font: assets.regular, fontSize: 10.5),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 28),
            _buildSignatureRow(assets, user.hoTen),
          ],
        ),
      );
      return doc.save();
    });
  }

  /// 2. Xuất Biên Bản Thẩm Định & Chốt Điểm Cấp Dưới - Dành cho Trưởng phòng / BOD
  static Future<void> exportSubordinateReviewPdf({
    required BuildContext context,
    required Map<String, dynamic> evaluation,
    required NhanVien reviewer,
  }) async {
    final empName = evaluation['hoTen']?.toString() ?? 'Nhân viên';
    await _presentPdf(context, 'Bien_Ban_Tham_Dinh_$empName.pdf', () async {
      final assets = await _loadAssets();
      final doc = pw.Document(
        theme: pw.ThemeData.withFont(base: assets.regular, bold: assets.bold),
      );

      final role = evaluation['chucVu']?.toString() ?? 'Chuyên viên';
      final tenure = evaluation['thamNienChiTiet']?.toString() ?? '--';
      final iotScore = evaluation['iotDisciplineScore']?.toString() ?? '4.8';
      final iotRate = evaluation['iotRate']?.toString() ?? '96.0';
      final dssFinal = evaluation['diemQuanLyChot']?.toString() ?? '--';
      final box9 = evaluation['viTri9Box']?.toString() ?? 'Chưa phân loại';
      final empNote = evaluation['nhanXetTuCham']?.toString() ?? 'Không có';
      final mgrNote = evaluation['nhanXetQuanLy']?.toString() ?? 'Không có';

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(28),
          build: (ctx) => [
            _buildHeader(
              assets: assets,
              title: 'BIÊN BẢN THẨM ĐỊNH & CHỐT ĐIỂM ĐÁNH GIÁ (DSS)',
              subtitle: 'Phiếu đánh giá được Quản lý trực tiếp thẩm định độc lập & phê duyệt',
              exporter: '${reviewer.hoTen} (Người thẩm định)',
            ),
            pw.SizedBox(height: 14),
            _infoBox(assets, [
              ['Nhân sự được đánh giá:', '$empName ($role)'],
              ['Thâm niên:', tenure],
              ['Chuyên cần IoT (Khóa cứng):', '$iotScore / 5.0 (Đúng giờ $iotRate%)'],
              ['Điểm DSS chốt cuối cùng:', '$dssFinal / 5.0 • Xếp loại: $box9'],
            ]),
            pw.SizedBox(height: 12),
            pw.Text('Ý kiến tự đánh giá của nhân viên:', style: pw.TextStyle(font: assets.bold, fontSize: 11)),
            pw.SizedBox(height: 4),
            pw.Text(empNote, style: pw.TextStyle(font: assets.regular, fontSize: 10.5)),
            pw.SizedBox(height: 12),
            pw.Text('Nhận xét & Định hướng của Quản lý:', style: pw.TextStyle(font: assets.bold, fontSize: 11)),
            pw.SizedBox(height: 4),
            pw.Text(mgrNote, style: pw.TextStyle(font: assets.regular, fontSize: 10.5)),
            pw.SizedBox(height: 28),
            _buildSignatureRow(assets, reviewer.hoTen),
          ],
        ),
      );
      return doc.save();
    });
  }

  /// 3. Xuất Báo Cáo Điều Hành Tổng Hợp BOD (9-Box & Cảnh Báo AI) - Dành cho Giám đốc / Admin
  static Future<void> exportBodExecutivePdf({
    required BuildContext context,
    required NhanVien user,
    required Map<String, dynamic> matrix,
    required List<Map<String, dynamic>> risks,
    required int totalAssessed,
  }) async {
    await _presentPdf(context, 'Bao_Cao_Dieu_Hanh_BOD_DSS.pdf', () async {
      final assets = await _loadAssets();
      final doc = pw.Document(
        theme: pw.ThemeData.withFont(base: assets.regular, bold: assets.bold),
      );

      final matrixRows = matrix.entries.map((e) {
        final emps = (e.value is List) ? (e.value as List) : const [];
        final names = emps
            .map((x) => x is Map ? (x['hoTen']?.toString() ?? '') : x.toString())
            .where((s) => s.isNotEmpty)
            .take(8)
            .join(', ');
        return [
          e.key,
          '${emps.length}',
          names.isEmpty ? 'Chưa có nhân sự' : names,
        ];
      }).toList();

      final riskRows = risks.take(15).map((r) => [
            '#${r['idNhanVien'] ?? '--'}',
            r['hoTen']?.toString() ?? '--',
            '${r['tyLeRuiRo'] ?? '--'}%',
            r['mucDoCanhBao']?.toString() ?? '--',
            r['nguyenNhanChinh']?.toString() ?? '--',
          ]).toList();

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (ctx) => [
            _buildHeader(
              assets: assets,
              title: 'BÁO CÁO ĐIỀU HÀNH NHÂN TÀI & DỰ BÁO RỦI RO AI (BOD)',
              subtitle: 'Tổng số nhân sự đã đánh giá: $totalAssessed • Ma trận 9-Box & Random Forest',
              exporter: user.hoTen,
            ),
            pw.SizedBox(height: 12),
            pw.Text('1. PHÂN BỔ NHÂN TÀI TRÊN MA TRẬN 9-BOX (DSS)',
                style: pw.TextStyle(font: assets.bold, fontSize: 11.5, color: PdfColors.blue900)),
            pw.SizedBox(height: 6),
            _buildTable(
              assets: assets,
              headers: ['Nhóm 9-Box', 'SL', 'Nhân sự tiêu biểu'],
              rows: matrixRows.isEmpty ? [['Chưa có dữ liệu', '0', '--']] : matrixRows,
            ),
            pw.SizedBox(height: 14),
            pw.Text('2. CẢNH BÁO NGUY CƠ NGHỈ VIỆC (MÔ HÌNH AI RANDOM FOREST)',
                style: pw.TextStyle(font: assets.bold, fontSize: 11.5, color: PdfColors.red900)),
            pw.SizedBox(height: 6),
            _buildTable(
              assets: assets,
              headers: ['Mã', 'Họ & Tên', 'Rủi ro', 'Mức độ', 'Nguyên nhân XAI'],
              rows: riskRows.isEmpty ? [['--', 'Không có cảnh báo', '--', '--', '--']] : riskRows,
            ),
            pw.SizedBox(height: 24),
            _buildSignatureRow(assets, user.hoTen),
          ],
        ),
      );
      return doc.save();
    });
  }

  /// 4. Xuất Bảng Kê Nhật Ký Chấm Công IoT (Wokwi ESP32) - Mọi vai trò
  static Future<void> exportIotLogsPdf({
    required BuildContext context,
    required NhanVien user,
    required List<Map<String, dynamic>> logs,
  }) async {
    await _presentPdf(context, 'Nhat_Ky_Cham_Cong_IoT_Wokwi.pdf', () async {
      final assets = await _loadAssets();
      final doc = pw.Document(
        theme: pw.ThemeData.withFont(base: assets.regular, bold: assets.bold),
      );

      final rows = logs.take(40).map((l) => [
            l['timestamp']?.toString() ?? '--',
            '#${l['employeeCode'] ?? '--'}',
            l['hoTen']?.toString() ?? '--',
            l['type']?.toString() ?? 'CHECK-IN',
            '${l['temperature'] ?? 26.5}°C / ${l['humidity'] ?? 60}%',
            l['status']?.toString() ?? '--',
          ]).toList();

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (ctx) => [
            _buildHeader(
              assets: assets,
              title: 'BẢNG KÊ NHẬT KÝ CHẤM CÔNG IOT (WOKWI ESP32)',
              subtitle: 'Dữ liệu đồng bộ tự động dùng khóa cứng điểm chuyên cần KPI',
              exporter: user.hoTen,
            ),
            pw.SizedBox(height: 12),
            _buildTable(
              assets: assets,
              headers: ['Thời gian', 'Mã', 'Họ & Tên', 'Loại', 'Nhiệt/Ẩm', 'Trạng thái'],
              rows: rows.isEmpty ? [['--', '--', 'Chưa có dữ liệu', '--', '--', '--']] : rows,
            ),
            pw.SizedBox(height: 24),
            _buildSignatureRow(assets, user.hoTen),
          ],
        ),
      );
      return doc.save();
    });
  }

  /// 5. Xuất Danh Sách Hồ Sơ Nhân Viên PDF
  static Future<void> exportEmployeesListPdf({
    required BuildContext context,
    required NhanVien user,
    required List<NhanVien> employees,
  }) async {
    await _presentPdf(context, 'Danh_Sach_Nhan_Su_HRM.pdf', () async {
      final assets = await _loadAssets();
      final doc = pw.Document(
        theme: pw.ThemeData.withFont(base: assets.regular, bold: assets.bold),
      );

      final rows = employees.map((e) => [
            '#${e.idNhanVien}',
            '${e.hoTen}\n@${e.tenDangNhap}',
            e.email,
            '${e.gioiTinh ?? "Nam"}, ${e.tuoi ?? 26}t',
            e.thamNienHienThi,
            '${e.khoangCachDiLam ?? 5} km',
          ]).toList();

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (ctx) => [
            _buildHeader(
              assets: assets,
              title: 'DANH SÁCH HỒ SƠ NHÂN VIÊN TOÀN CÔNG TY',
              subtitle: 'Tổng số hồ sơ trong báo cáo: ${employees.length} nhân sự',
              exporter: user.hoTen,
            ),
            pw.SizedBox(height: 12),
            _buildTable(
              assets: assets,
              headers: ['Mã', 'Họ & Tên', 'Email', 'Giới/Tuổi', 'Thâm niên', 'Khoảng cách'],
              rows: rows.isEmpty ? [['--', 'Trống', '--', '--', '--', '--']] : rows,
            ),
            pw.SizedBox(height: 24),
            _buildSignatureRow(assets, user.hoTen),
          ],
        ),
      );
      return doc.save();
    });
  }

  static pw.Widget _buildHeader({
    required _PdfAssets assets,
    required String title,
    required String subtitle,
    required String exporter,
  }) {
    final now = DateTime.now();
    final timeStr =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: PdfColors.blue900, width: 1.5)),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          if (assets.logo != null) ...[
            pw.ClipOval(
              child: pw.Image(assets.logo!, width: 46, height: 46, fit: pw.BoxFit.cover),
            ),
            pw.SizedBox(width: 12),
          ],
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(title, style: pw.TextStyle(font: assets.bold, fontSize: 13.5, color: PdfColors.blue900)),
                pw.SizedBox(height: 2),
                pw.Text(subtitle, style: pw.TextStyle(font: assets.regular, fontSize: 9.5, color: PdfColors.grey700)),
                pw.SizedBox(height: 3),
                pw.Text(
                  'Người xuất: $exporter • Thời gian: $timeStr',
                  style: pw.TextStyle(font: assets.regular, fontSize: 8.5, color: PdfColors.grey600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _infoBox(_PdfAssets assets, List<List<String>> pairs) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(
        children: pairs.map((p) {
          return pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 2),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(
                  width: 155,
                  child: pw.Text(p[0], style: pw.TextStyle(font: assets.bold, fontSize: 10)),
                ),
                pw.Expanded(
                  child: pw.Text(p[1], style: pw.TextStyle(font: assets.regular, fontSize: 10)),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  static pw.Widget _buildTable({
    required _PdfAssets assets,
    required List<String> headers,
    required List<List<String>> rows,
  }) {
    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      headerStyle: pw.TextStyle(font: assets.bold, fontSize: 9.5, color: PdfColors.blue900),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.blue50),
      cellStyle: pw.TextStyle(font: assets.regular, fontSize: 9),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.6),
    );
  }

  static pw.Widget _buildSignatureRow(_PdfAssets assets, String signerName) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Column(
          children: [
            pw.Text('NGƯỜI LẬP BÁO CÁO', style: pw.TextStyle(font: assets.bold, fontSize: 10)),
            pw.SizedBox(height: 36),
            pw.Text('($signerName)', style: pw.TextStyle(font: assets.regular, fontSize: 9.5)),
          ],
        ),
        pw.Column(
          children: [
            pw.Text('XÁC NHẬN BAN GIÁM ĐỐC / HR', style: pw.TextStyle(font: assets.bold, fontSize: 10)),
            pw.SizedBox(height: 36),
            pw.Text('(Ký và ghi rõ họ tên)', style: pw.TextStyle(font: assets.regular, fontSize: 9.5)),
          ],
        ),
      ],
    );
  }
}

class _PdfAssets {
  final pw.Font regular;
  final pw.Font bold;
  final pw.MemoryImage? logo;

  _PdfAssets({required this.regular, required this.bold, required this.logo});
}
