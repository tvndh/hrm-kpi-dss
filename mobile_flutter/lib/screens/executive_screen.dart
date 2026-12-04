import 'package:material_ui/material_ui.dart';

import '../models/nhan_vien.dart';
import '../services/api_service.dart';
import '../services/pdf_report_service.dart';
import '../theme/app_theme.dart';
import 'employee_directory_screen.dart';
import 'iot_attendance_screen.dart';
import 'ai_hub_screen.dart';
import 'ai_chat_screen.dart';

class ExecutiveScreen extends StatefulWidget {
  final NhanVien? currentUser;
  const ExecutiveScreen({super.key, this.currentUser});

  @override
  State<ExecutiveScreen> createState() => _ExecutiveScreenState();
}

class _ExecutiveScreenState extends State<ExecutiveScreen> {
  final ApiService _api = ApiService();
  bool _isLoading = true;
  Map<String, dynamic>? _matrixData;

  NhanVien get _effectiveUser =>
      widget.currentUser ??
      NhanVien(
        idNhanVien: 999,
        tenDangNhap: 'admin',
        hoTen: 'Quản Trị Viên Hệ Thống',
        email: 'admin@company.com',
      );
  List<Map<String, dynamic>> _aiRisks = [];

  @override
  void initState() {
    super.initState();
    _loadExecutiveData();
  }

  Future<void> _loadExecutiveData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _api.getCompany9BoxMatrix(),
        _api.getAllAiRisks(),
      ]);
      if (mounted) {
        setState(() {
          _matrixData = results[0] is Map
              ? Map<String, dynamic>.from(results[0] as Map)
              : null;
          _aiRisks =
              (results[1] as List?)
                  ?.map((e) => Map<String, dynamic>.from(e as Map))
                  .toList() ??
              [];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Color _getBoxColor(String boxName) {
    if (boxName.contains('Star')) return AppTheme.success;
    if (boxName.contains('High Potential')) return AppTheme.primaryLight;
    if (boxName.contains('Core') || boxName.contains('High Performer')) {
      return AppTheme.secondary;
    }
    if (boxName.contains('cải thiện') ||
        boxName.contains('Dilemma') ||
        boxName.contains('Enigma')) {
      return AppTheme.warning;
    }
    return AppTheme.danger;
  }

  void _showBoxDetail(String boxName, List<dynamic> employees) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.65,
          maxChildSize: 0.9,
          minChildSize: 0.4,
          expand: false,
          builder: (_, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          boxName,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: _getBoxColor(boxName),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _getBoxColor(boxName).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${employees.length} nhân sự',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: _getBoxColor(boxName),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 8),

                  Expanded(
                    child: employees.isEmpty
                        ? const Center(
                            child: Text(
                              'Chưa có nhân sự.',
                              style: TextStyle(color: AppTheme.textMuted),
                            ),
                          )
                        : ListView.separated(
                            controller: scrollController,
                            itemCount: employees.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final item = employees[i];
                              final emp = (item is Map)
                                  ? Map<String, dynamic>.from(item)
                                  : <String, dynamic>{};
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              emp['hoTen']?.toString() ??
                                                  'Nhân viên',
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Tổng: ${emp['diemChung'] ?? ''}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: AppTheme.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'KPI: ${emp['diemKpi']} • ASK: ${emp['diemNangLuc']}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppTheme.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: AppTheme.surfaceVariant,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Text(
                                          '💡 Quyết sách: ${emp['deXuat'] ?? ''}',
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      SizedBox(
                                        width: double.infinity,
                                        child: OutlinedButton.icon(
                                          onPressed: () {
                                            Navigator.pop(ctx);
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  'Đã duyệt quyết sách cho ${emp['hoTen']}.',
                                                ),
                                                backgroundColor:
                                                    AppTheme.success,
                                              ),
                                            );
                                          },
                                          icon: const Icon(
                                            Icons.check_circle_outline,
                                            size: 16,
                                          ),
                                          label: const Text(
                                            'Phê duyệt',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final rawMatrix = _matrixData?['matrix'];
    final matrix = (rawMatrix is Map)
        ? Map<String, dynamic>.from(rawMatrix)
        : <String, dynamic>{};
    final totalAssessed = _matrixData?['totalAssessed'] ?? 0;

    return RefreshIndicator(
      onRefresh: _loadExecutiveData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Executive Header Banner
            _buildExecutiveBanner(totalAssessed),
            const SizedBox(height: 16),

            // Top KPIs & Analytics Cards (2x2 Grid đồng bộ Web)
            _buildBODStatsGrid(),
            const SizedBox(height: 16),

            // Quick Navigation Actions (Đồng bộ các phân hệ Web)
            _buildQuickNavActions(),
            const SizedBox(height: 16),

            // Company 9-Box Talent Matrix (Interactive)
            _buildCompany9BoxMatrix(matrix),
            const SizedBox(height: 16),

            // AI Attrition Risk Alert for BOD
            _buildAiRiskSection(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildExecutiveBanner(dynamic total) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.admin_panel_settings_rounded,
                  color: Colors.amber,
                  size: 32,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BẢNG ĐIỀU HÀNH BAN GIÁM ĐỐC',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Giám Sát Nhân Tài & DSS',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Toàn bộ 53 nhân sự • Quý 4/2026',
                      style: TextStyle(color: Colors.white60, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber.shade700,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      '✅ Đã phê duyệt quyết sách DSS Quý 4/2026.',
                    ),
                    backgroundColor: AppTheme.success,
                    duration: Duration(seconds: 3),
                  ),
                );
              },
              icon: const Icon(Icons.verified_rounded, size: 18),
              label: const Text(
                'Duyệt toàn bộ',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white38),
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                final rawMatrix = _matrixData?['matrix'];
                final matrixMap = (rawMatrix is Map)
                    ? Map<String, dynamic>.from(rawMatrix)
                    : <String, dynamic>{};
                PdfReportService.exportBodExecutivePdf(
                  context: context,
                  user: _effectiveUser,
                  matrix: matrixMap,
                  risks: _aiRisks,
                  totalAssessed: (_matrixData?['totalAssessed'] as int?) ?? 53,
                );
              },
              icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
              label: const Text(
                'Xuất PDF',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBODStatsGrid() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _statCard(
                'TỔNG NHÂN SỰ',
                '53',
                '100% công ty',
                Icons.groups_rounded,
                AppTheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                'STAR & TIỀM NĂNG',
                '35%',
                'Nhân sự cấp cao',
                Icons.star_rounded,
                AppTheme.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _statCard(
                'CẢNH BÁO AI',
                '4',
                'Nguy cơ rời bỏ',
                Icons.warning_amber_rounded,
                AppTheme.danger,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                'ĐIỂM TRUNG BÌNH DSS',
                '4.15',
                'S = 0.6 KPI + 0.4 ASK',
                Icons.score_rounded,
                AppTheme.secondary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickNavActions() {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.sync_rounded, color: AppTheme.primary, size: 18),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Truy cập nhanh:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (ctx) => EmployeeDirectoryScreen(
                            currentUser: _effectiveUser,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.people_outline, size: 16),
                    label: const Text(
                      'Nhân sự',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (ctx) =>
                              IotAttendanceScreen(currentUser: _effectiveUser),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.fingerprint,
                      size: 16,
                      color: AppTheme.secondary,
                    ),
                    label: const Text(
                      'Trạm IoT',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (ctx) =>
                              AiHubScreen(currentUser: _effectiveUser),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.smart_toy_rounded,
                      size: 16,
                      color: Colors.purple,
                    ),
                    label: const Text(
                      '4 Mô Hình AI',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (ctx) =>
                              AiChatScreen(currentUser: _effectiveUser),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.chat_bubble_rounded,
                      size: 16,
                      color: Colors.purple,
                    ),
                    label: const Text(
                      'Chatbot AI',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(
    String label,
    String value,
    String sub,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: AppTheme.textMuted,
            ),
          ),
          Text(
            sub,
            style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildCompany9BoxMatrix(Map<String, dynamic> matrix) {
    final gridItems = [
      [
        'Enigma (Chưa phát huy)',
        'High Potential (Tiềm năng cao)',
        'Star (Ngôi sao)',
      ],
      [
        'Dilemma (Cần cải thiện)',
        'Core Player (Trụ cột công ty)',
        'High Performer (Chuyên gia hiệu suất)',
      ],
      [
        'Risk (Nguy cơ đào thải)',
        'Effective (Nhân viên trung bình)',
        'Solid Professional (Chuyên môn vững chắc)',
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
                  Icons.grid_4x4_rounded,
                  color: AppTheme.primary,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Ma trận 9-Box',
                    style: const TextStyle(
                      fontSize: 16,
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
              'Chọn ô để xem và phê duyệt.',
              style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 14),

            Table(
              border: TableBorder.all(color: AppTheme.border, width: 1),
              children: gridItems.map((row) {
                return TableRow(
                  children: row.map((boxName) {
                    final employees = (matrix[boxName] as List<dynamic>?) ?? [];
                    final count = employees.length;
                    final color = _getBoxColor(boxName);

                    return InkWell(
                      onTap: () => _showBoxDetail(boxName, employees),
                      child: Container(
                        height: 72,
                        padding: const EdgeInsets.all(4),
                        color: count > 0
                            ? color.withValues(alpha: 0.08)
                            : Colors.white,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '$count',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              boxName.split('(')[0].trim(),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: color,
                              ),
                            ),
                          ],
                        ),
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

  Widget _buildAiRiskSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.smart_toy_rounded,
                  color: AppTheme.danger,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Cảnh báo nghỉ việc (AI)',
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
            const SizedBox(height: 6),
            const Text(
              'Nhân sự có nguy cơ nghỉ việc cao:',
              style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 12),

            if (_aiRisks.isEmpty)
              const Text('Chưa có dữ liệu dự báo AI.')
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _aiRisks.take(4).length,
                separatorBuilder: (context, index) => const SizedBox(height: 8),
                itemBuilder: (_, index) {
                  final item = _aiRisks[index];
                  final isHigh =
                      (item['mucDoCanhBao'] ?? '').toString().toUpperCase() ==
                      'HIGH';
                  final riskColor = isHigh ? AppTheme.danger : AppTheme.warning;

                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: riskColor.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: riskColor.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: riskColor.withValues(alpha: 0.15),
                          child: Text(
                            '#${item['idNhanVien']}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: riskColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item['hoTen']?.toString() ??
                                          'Nhân viên #${item['idNhanVien']}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${item['tyLeRuiRo']}% ${item['mucDoCanhBao']}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                      color: riskColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item['nguyenNhanChinh']?.toString() ??
                                    'Chưa rõ nguyên nhân',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
