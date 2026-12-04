import 'package:material_ui/material_ui.dart';

import '../models/nhan_vien.dart';
import '../models/dss_result.dart';
import '../services/api_service.dart';
import '../services/pdf_report_service.dart';
import '../theme/app_theme.dart';

class ResultScreen extends StatefulWidget {
  final NhanVien user;

  const ResultScreen({super.key, required this.user});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  final ApiService _api = ApiService();
  DssResult? _dss;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDss();
  }

  Future<void> _loadDss() async {
    setState(() => _isLoading = true);
    try {
      final data = await _api.getDssResult(widget.user.idNhanVien);
      if (mounted) {
        setState(() {
          _dss = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_dss == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.assessment_outlined,
                size: 64,
                color: AppTheme.textMuted,
              ),
              const SizedBox(height: 16),
              const Text(
                'Chưa có dữ liệu DSS',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Hãy tự đánh giá hoặc chờ quản lý duyệt.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadDss,
                child: const Text('Làm mới'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadDss,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Hero 9-Box Classification Banner
            _buildHeroBanner(),
            const SizedBox(height: 12),

            // Xuất Phiếu Đánh Giá PDF (Dành cho mọi vai trò)
            OutlinedButton.icon(
              onPressed: () => PdfReportService.exportPersonalDssPdf(
                context: context,
                user: widget.user,
                dss: _dss!,
              ),
              icon: const Icon(Icons.picture_as_pdf_rounded, color: AppTheme.primary),
              label: const Text(
                'Xuất PDF',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                side: const BorderSide(color: AppTheme.primary),
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // DSS Talent Policy Recommendation
            _buildPolicyCard(),
            const SizedBox(height: 16),

            // ASK Competency Breakdown
            _buildCompetencyBreakdown(),
            const SizedBox(height: 16),

            // Visual 9-Box Matrix Grid
            _build9BoxMatrixVisualizer(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E3A8A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'XẾP HẠNG MA TRẬN NHÂN TÀI 9-BOX',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _dss!.viTri9Box,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 18),

          // Scores Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _bannerScoreCol(
                  'KPI (60%)',
                  _dss!.tongDiemKpi.toStringAsFixed(1),
                  Colors.white,
                ),
                Container(height: 32, width: 1, color: Colors.white24),
                _bannerScoreCol(
                  'ASK (40%)',
                  _dss!.tongDiemNangLuc.toStringAsFixed(1),
                  Colors.white,
                ),
                Container(height: 32, width: 1, color: Colors.white24),
                _bannerScoreCol(
                  'Tổng Hợp DSS',
                  _dss!.diemDanhGiaChung.toStringAsFixed(2),
                  const Color(0xFF60A5FA),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bannerScoreCol(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.white70),
        ),
      ],
    );
  }

  Widget _buildPolicyCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.workspace_premium_rounded,
                  color: AppTheme.primary,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Đề Xuất Chính Sách Nhân Tài (DSS)',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.border),
              ),
              child: Text(
                _dss!.deXuat,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textPrimary,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Thời điểm tính toán: ${_dss!.ngayTinhToan != null ? _dss!.ngayTinhToan!.substring(0, 10) : 'Gần nhất'}',
              style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompetencyBreakdown() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.bar_chart_rounded,
                  color: AppTheme.secondary,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Chi Tiết Năng Lực ASK',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _skillBar(
              'Kiến thức chuyên môn (Knowledge)',
              0.85,
              '4.25 / 5.0',
              AppTheme.primary,
            ),
            const SizedBox(height: 12),
            _skillBar(
              'Kỹ năng giải quyết bài toán (Skill)',
              0.82,
              '4.10 / 5.0',
              AppTheme.secondary,
            ),
            const SizedBox(height: 12),
            _skillBar(
              'Thái độ & Trách nhiệm (Attitude)',
              0.90,
              '4.50 / 5.0',
              AppTheme.success,
            ),
          ],
        ),
      ),
    );
  }

  Widget _skillBar(String title, double percent, String score, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              score,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: percent,
            minHeight: 8,
            backgroundColor: AppTheme.border,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Widget _build9BoxMatrixVisualizer() {
    // 3x3 Grid
    // Y: Potential (High, Med, Low)
    // X: Performance (Low, Med, High)
    final boxes = [
      // Row 1: High Potential
      [
        'Enigma\n(Chưa phát huy)',
        'High Potential\n(Tiềm năng cao)',
        'Star\n(Ngôi sao)',
      ],
      // Row 2: Medium Potential
      [
        'Dilemma\n(Cần cải thiện)',
        'Core Player\n(Trụ cột)',
        'High Performer\n(Hiệu suất cao)',
      ],
      // Row 3: Low Potential
      [
        'Risk\n(Nguy cơ đào thải)',
        'Effective\n(Trung bình)',
        'Solid Professional\n(Chuyên môn tốt)',
      ],
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.grid_view_rounded,
                  color: AppTheme.info,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Vị Trí Trên Ma Trận 9-Box',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Trục tung: Tiềm năng (ASK) • Trục hoành: Hiệu suất (KPI)',
              style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 14),

            Table(
              border: TableBorder.all(color: AppTheme.border, width: 1),
              children: boxes.map((row) {
                return TableRow(
                  children: row.map((boxName) {
                    final cleanName = boxName.replaceAll('\n', ' ');
                    final isCurrent = _dss!.viTri9Box.toLowerCase().contains(
                      cleanName.split('(')[0].trim().toLowerCase(),
                    );

                    return Container(
                      height: 64,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(4),
                      color: isCurrent
                          ? AppTheme.primary.withValues(alpha: 0.18)
                          : Colors.white,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (isCurrent)
                            const Text(
                              '📍 BẠN Ở ĐÂY',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.primaryDark,
                              ),
                            ),
                          Text(
                            boxName,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: isCurrent
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: isCurrent
                                  ? AppTheme.primaryDark
                                  : AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
