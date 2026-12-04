import 'package:material_ui/material_ui.dart';

import '../models/nhan_vien.dart';
import '../services/api_service.dart';
import '../services/pdf_report_service.dart';
import '../theme/app_theme.dart';

class EvaluationScreen extends StatefulWidget {
  final NhanVien user;
  final Function(int targetTab) onNavigateTab;

  const EvaluationScreen({
    super.key,
    required this.user,
    required this.onNavigateTab,
  });

  @override
  State<EvaluationScreen> createState() => _EvaluationScreenState();
}

class _EvaluationScreenState extends State<EvaluationScreen> {
  final ApiService _api = ApiService();

  // Chế độ dành cho Quản lý / Trưởng phòng:
  // 0: Tự đánh giá cá nhân (Self-Evaluation)
  // 1: Duyệt & Chấm điểm nhân viên cấp dưới (Manager Review)
  int _evaluationTabMode = 0;

  // Trạng thái tự đánh giá cá nhân
  bool _isFillingForm = false;
  bool _isSubmitted = false;
  bool _isSubmitting = false;

  // Điểm tự chấm mặc định cá nhân
  int? _kpiProgress;
  int? _kpiQuality;
  int? _kpiInitiative;
  double _iotDisciplineScore = 4.8;
  int _iotDays = 22;
  double _iotRate = 95.5;

  int? _askKnowledge;
  int? _askSkill;
  int? _askAttitude;

  final TextEditingController _feedbackController = TextEditingController();

  // ================= DÀNH CHO TRƯỞNG PHÒNG CHẤM CẤP DƯỚI =================
  List<Map<String, dynamic>> _subordinatesList = [];
  bool _loadingSubordinates = false;
  String _subordinateFilter = 'ALL'; // ALL, PENDING, COMPLETED
  Map<String, dynamic>? _selectedSubordinate;

  // Điểm do Quản lý chấm lại cho nhân viên cấp dưới
  int? _mgrKpiProgress;
  int? _mgrKpiQuality;
  int? _mgrKpiInitiative;
  int? _mgrAskKnowledge;
  int? _mgrAskSkill;
  int? _mgrAskAttitude;
  final TextEditingController _mgrCommentController = TextEditingController();
  bool _isSubmittingReview = false;

  bool get _isManager =>
      widget.user.idVaiTro == 3 ||
      widget.user.idVaiTro == 1 ||
      widget.user.idVaiTro == 2 ||
      widget.user.tenDangNhap.toLowerCase() == 'truongphong' ||
      widget.user.tenDangNhap.toLowerCase() == 'bgd' ||
      widget.user.tenDangNhap.toLowerCase() == 'admin';

  @override
  void initState() {
    super.initState();
    _loadIotSync();
    if (_isManager) {
      _loadSubordinates();
      // Nếu là Trưởng phòng, mở mặc định tab Chấm điểm cấp dưới
      if (widget.user.idVaiTro == 3 || widget.user.tenDangNhap.toLowerCase() == 'truongphong') {
        _evaluationTabMode = 1;
      }
    }
  }

  Future<void> _loadIotSync() async {
    final data = await _api.getIotKpiSync(widget.user.idNhanVien);
    if (mounted) {
      setState(() {
        _iotDisciplineScore =
            (data['diemChuyenCan'] as num?)?.toDouble() ?? 4.8;
        _iotDays = (data['soNgayDiLam'] as num?)?.toInt() ?? 22;
        _iotRate = (data['tiLeDungGio'] as num?)?.toDouble() ?? 95.5;
      });
    }
  }

  Future<void> _loadSubordinates() async {
    setState(() => _loadingSubordinates = true);
    final list = await _api.getManagerEvaluations(widget.user.idNhanVien);
    if (mounted) {
      setState(() {
        _subordinatesList = list;
        _loadingSubordinates = false;
      });
    }
  }

  int get _pendingSubordinateCount {
    return _subordinatesList.where((e) => e['trangThai'] == 'SELF_SUBMITTED').length;
  }

  @override
  void dispose() {
    _feedbackController.dispose();
    _mgrCommentController.dispose();
    super.dispose();
  }

  // =========================================================================
  // LOGIC TỰ CHẤM CÁ NHÂN
  // =========================================================================
  bool get _allCriteriaRated {
    return _kpiProgress != null &&
        _kpiQuality != null &&
        _kpiInitiative != null &&
        _askKnowledge != null &&
        _askSkill != null &&
        _askAttitude != null;
  }

  double get _calculatedKpiScore {
    final p = _kpiProgress ?? 0;
    final q = _kpiQuality ?? 0;
    final i = _kpiInitiative ?? 0;
    return (p + q + i + _iotDisciplineScore) / 4.0;
  }

  double get _calculatedAskScore {
    final k = _askKnowledge ?? 0;
    final s = _askSkill ?? 0;
    final a = _askAttitude ?? 0;
    return (k + s + a) / 3.0;
  }

  double get _combinedScore {
    return (0.6 * _calculatedKpiScore) + (0.4 * _calculatedAskScore);
  }

  Future<void> _handleSubmit() async {
    if (!_allCriteriaRated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Hãy chấm đủ tất cả tiêu chí trước khi nộp.'),
          backgroundColor: AppTheme.warning,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      await _api.submitSelfEvaluation(
        idNhanVien: widget.user.idNhanVien,
        scores: {
          'kpiProgress': _kpiProgress!.toDouble(),
          'kpiQuality': _kpiQuality!.toDouble(),
          'kpiInitiative': _kpiInitiative!.toDouble(),
          'askKnowledge': _askKnowledge!.toDouble(),
          'askSkill': _askSkill!.toDouble(),
          'askAttitude': _askAttitude!.toDouble(),
        },
        feedback: _feedbackController.text.trim(),
        user: widget.user,
      );

      if (!mounted) return;

      setState(() {
        _isSubmitted = true;
        _isFillingForm = false;
      });

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Text('🎉 '),
              Expanded(
                child: Text(
                  'Đã nộp phiếu',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Đã nộp phiếu. Chuyển cho quản lý thẩm định:',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    _dialogRow('Điểm KPI dự kiến (60%):', '${_calculatedKpiScore.toStringAsFixed(2)} / 5.0'),
                    const SizedBox(height: 4),
                    _dialogRow('Điểm ASK dự kiến (40%):', '${_calculatedAskScore.toStringAsFixed(2)} / 5.0'),
                    const Divider(),
                    _dialogRow('Tổng điểm DSS:', '${_combinedScore.toStringAsFixed(2)} / 5.0', isBold: true),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Đóng'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                widget.onNavigateTab(2);
              },
              child: const Text('Xem báo cáo'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi khi gửi phiếu: $e'), backgroundColor: AppTheme.danger),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _dialogRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.normal,
            color: isBold ? AppTheme.primary : AppTheme.textSecondary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            color: isBold ? AppTheme.primary : AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }

  // =========================================================================
  // LOGIC DÀNH CHO TRƯỞNG PHÒNG CHẤM ĐIỂM CẤP DƯỚI
  // =========================================================================
  void _openSubordinateReview(Map<String, dynamic> item) {
    setState(() {
      _selectedSubordinate = item;
      // Không tự động chấm sẵn: để null để Quản lý tự thẩm định và chấm từng sao khách quan
      _mgrKpiProgress = null;
      _mgrKpiQuality = null;
      _mgrKpiInitiative = null;
      _mgrAskKnowledge = null;
      _mgrAskSkill = null;
      _mgrAskAttitude = null;
      _mgrCommentController.text = (item['nhanXetQuanLy'] as String?) ?? '';
    });
  }

  bool get _allMgrCriteriaRated {
    return _mgrKpiProgress != null &&
        _mgrKpiQuality != null &&
        _mgrKpiInitiative != null &&
        _mgrAskKnowledge != null &&
        _mgrAskSkill != null &&
        _mgrAskAttitude != null;
  }

  double get _calculatedMgrKpiScore {
    final p = _mgrKpiProgress ?? 0;
    final q = _mgrKpiQuality ?? 0;
    final i = _mgrKpiInitiative ?? 0;
    final iot = (_selectedSubordinate?['iotDisciplineScore'] as num?)?.toDouble() ?? 4.8;
    return (p + q + i + iot) / 4.0;
  }

  double get _calculatedMgrAskScore {
    final k = _mgrAskKnowledge ?? 0;
    final s = _mgrAskSkill ?? 0;
    final a = _mgrAskAttitude ?? 0;
    return (k + s + a) / 3.0;
  }

  double get _calculatedMgrCombinedScore {
    return (0.6 * _calculatedMgrKpiScore) + (0.4 * _calculatedMgrAskScore);
  }

  String get _calculatedMgr9BoxClassification {
    if (!_allMgrCriteriaRated) return 'Đang chờ chấm đủ 6 tiêu chí';
    final score = _calculatedMgrCombinedScore;
    if (score >= 4.3) return 'Star (Ngôi sao)';
    if (score >= 3.8) return 'High Potential (Tiềm năng cao)';
    if (score >= 3.2) return 'Core Player (Trụ cột công ty)';
    return 'Cần cải thiện (PIP)';
  }

  Future<void> _handleManagerApprove() async {
    if (_selectedSubordinate == null) return;

    if (!_allMgrCriteriaRated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Hãy chấm đủ 6 tiêu chí trước khi duyệt.'),
          backgroundColor: AppTheme.warning,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    setState(() => _isSubmittingReview = true);

    try {
      final idPhieu = _selectedSubordinate!['idPhieuDanhGia'] as int? ?? 101;
      final empName = _selectedSubordinate!['hoTen'] ?? 'Nhân viên';

      final scoresList = [
        {'idChiTiet': 1, 'diemQuanLyCham': _mgrKpiProgress!, 'nhanXetQuanLy': 'Tiến độ hoàn thành'},
        {'idChiTiet': 2, 'diemQuanLyCham': _mgrKpiQuality!, 'nhanXetQuanLy': 'Chất lượng bàn giao'},
        {'idChiTiet': 3, 'diemQuanLyCham': _mgrKpiInitiative!, 'nhanXetQuanLy': 'Sáng kiến cải tiến'},
        {'idChiTiet': 4, 'diemQuanLyCham': _mgrAskKnowledge!, 'nhanXetQuanLy': 'Kiến thức nghiệp vụ'},
        {'idChiTiet': 5, 'diemQuanLyCham': _mgrAskSkill!, 'nhanXetQuanLy': 'Kỹ năng chuyên môn'},
        {'idChiTiet': 6, 'diemQuanLyCham': _mgrAskAttitude!, 'nhanXetQuanLy': 'Thái độ kỷ luật'},
      ];

      await _api.submitManagerReview(
        idPhieu: idPhieu,
        scores: scoresList,
        feedback: _mgrCommentController.text.trim(),
      );

      if (!mounted) return;

      final kpi = _calculatedMgrKpiScore;
      final ask = _calculatedMgrAskScore;
      final dss = _calculatedMgrCombinedScore;
      final box = _calculatedMgr9BoxClassification;

      setState(() {
        _selectedSubordinate!['trangThai'] = 'COMPLETED';
        _selectedSubordinate!['diemQuanLyChot'] = dss;
        _selectedSubordinate!['viTri9Box'] = box;
        _selectedSubordinate!['nhanXetQuanLy'] = _mgrCommentController.text.trim();
        _selectedSubordinate = null;
      });

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Row(
            children: [
              Text('🎉 '),
              Expanded(
                child: Text(
                  'Đã duyệt & kích hoạt DSS',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Đã duyệt phiếu cho $empName. Kết quả DSS:',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    _dialogRow('Điểm KPI Quản lý chốt (60%):', '${kpi.toStringAsFixed(2)} / 5.0'),
                    const SizedBox(height: 4),
                    _dialogRow('Điểm ASK Quản lý chốt (40%):', '${ask.toStringAsFixed(2)} / 5.0'),
                    const Divider(),
                    _dialogRow('Tổng điểm DSS:', '${dss.toStringAsFixed(2)} / 5.0', isBold: true),
                    const SizedBox(height: 4),
                    _dialogRow('Xếp loại 9-Box:', box, isBold: true),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Đóng'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi khi duyệt phiếu: $e'), backgroundColor: AppTheme.danger),
      );
    } finally {
      if (mounted) setState(() => _isSubmittingReview = false);
    }
  }

  // =========================================================================
  // GIAO DIỆN CHÍNH (BUILD)
  // =========================================================================
  @override
  Widget build(BuildContext context) {
    // 1. Nếu đang mở xem & chấm điểm chi tiết một nhân viên cấp dưới
    if (_selectedSubordinate != null) {
      return _buildManagerGradingFormView();
    }

    // 2. Nếu đang tự điền biểu mẫu tự chấm cá nhân
    if (_isFillingForm) {
      return _buildEvaluationFormView();
    }

    // 3. Nếu là Quản lý / Trưởng phòng: hiển thị thanh chuyển Tab ở trên cùng
    if (_isManager) {
      return Column(
        children: [
          _buildRoleTopTabBar(),
          Expanded(
            child: _evaluationTabMode == 1
                ? _buildSubordinatesListView()
                : _buildEvaluationListView(),
          ),
        ],
      );
    }

    // 4. Nếu là Nhân viên thông thường: chỉ hiển thị danh mục tự đánh giá cá nhân
    return _buildEvaluationListView();
  }

  // =========================================================================
  // THANH ĐIỀU HƯỚNG TAB DÀNH CHO TRƯỞNG PHÒNG
  // =========================================================================
  Widget _buildRoleTopTabBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _evaluationTabMode = 0),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: _evaluationTabMode == 0 ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: _evaluationTabMode == 0
                      ? [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 4)]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.person_outline_rounded,
                      size: 16,
                      color: _evaluationTabMode == 0 ? AppTheme.primary : AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Tự Chấm Cá Nhân',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: _evaluationTabMode == 0 ? AppTheme.primary : AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _evaluationTabMode = 1),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: _evaluationTabMode == 1 ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: _evaluationTabMode == 1
                      ? [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 4)]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.rate_review_rounded,
                      size: 16,
                      color: _evaluationTabMode == 1 ? AppTheme.secondary : AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Duyệt phiếu',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: _evaluationTabMode == 1 ? AppTheme.secondary : AppTheme.textSecondary,
                      ),
                    ),
                    if (_pendingSubordinateCount > 0) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.warning,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$_pendingSubordinateCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // VIEW: DANH SÁCH NHÂN VIÊN CẤP DƯỚI CẦN DUYỆT (DÀNH CHO TRƯỞNG PHÒNG)
  // =========================================================================
  Widget _buildSubordinatesListView() {
    if (_loadingSubordinates) {
      return const Center(child: CircularProgressIndicator());
    }

    final filteredList = _subordinatesList.where((item) {
      if (_subordinateFilter == 'PENDING') return item['trangThai'] == 'SELF_SUBMITTED';
      if (_subordinateFilter == 'COMPLETED') return item['trangThai'] == 'COMPLETED';
      return true;
    }).toList();

    return RefreshIndicator(
      onRefresh: _loadSubordinates,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Banner Header Trưởng Phòng
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F172A), Color(0xFF1E3A8A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'THẨM ĐỊNH & DUYỆT DSS',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const Icon(Icons.verified_user_rounded, color: Colors.white70, size: 20),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Đánh giá nhân sự',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Thẩm định KPI, ASK, chuyên cần IoT và xếp loại 9-Box.',
                    style: TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _statBadge('Tổng: ${_subordinatesList.length} nhân sự', Colors.white24),
                      const SizedBox(width: 8),
                      _statBadge('Chờ duyệt: $_pendingSubordinateCount', AppTheme.warning.withValues(alpha: 0.4)),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Bộ lọc trạng thái
            Row(
              children: [
                _filterChip('Tất Cả (${_subordinatesList.length})', 'ALL'),
                const SizedBox(width: 8),
                _filterChip('Chờ Chấm ($_pendingSubordinateCount)', 'PENDING'),
                const SizedBox(width: 8),
                _filterChip('Đã Duyệt', 'COMPLETED'),
              ],
            ),

            const SizedBox(height: 14),

            if (filteredList.isEmpty)
              Container(
                padding: const EdgeInsets.all(32),
                alignment: Alignment.center,
                child: const Column(
                  children: [
                    Icon(Icons.inbox_rounded, size: 48, color: AppTheme.textMuted),
                    SizedBox(height: 12),
                    Text(
                      'Không có phiếu phù hợp.',
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              )
            else
              ...filteredList.map((item) => _buildSubordinateCard(item)),
          ],
        ),
      ),
    );
  }

  Widget _statBadge(String label, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }

  Widget _filterChip(String label, String value) {
    final isSelected = _subordinateFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _subordinateFilter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primary : AppTheme.surfaceVariant,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
            color: isSelected ? Colors.white : AppTheme.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildSubordinateCard(Map<String, dynamic> item) {
    final status = item['trangThai'] as String? ?? 'DRAFT';
    final isPending = status == 'SELF_SUBMITTED';
    final isCompleted = status == 'COMPLETED';

    Color statusColor = AppTheme.textMuted;
    String statusText = 'Chưa nộp phiếu';
    if (isPending) {
      statusColor = AppTheme.warning;
      statusText = 'CHỜ BẠN CHẤM & DUYỆT';
    } else if (isCompleted) {
      statusColor = AppTheme.success;
      statusText = 'ĐÃ DUYỆT & KÍCH HOẠT DSS';
    }

    final hoTen = item['hoTen'] as String? ?? 'Nhân viên';
    final chucVu = item['chucVu'] as String? ?? 'Chuyên viên';
    final thamNien = item['thamNienChiTiet'] as String? ?? '2 năm';
    final iotRate = item['iotRate'] ?? 95.5;
    final iotScore = item['iotDisciplineScore'] ?? 4.8;
    final diemTuCham = item['diemTuChamChung'] ?? 4.3;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isPending ? AppTheme.warning.withValues(alpha: 0.5) : AppTheme.border,
          width: isPending ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top: User info + Status badge
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: isPending ? AppTheme.primary.withValues(alpha: 0.15) : AppTheme.surfaceVariant,
                  child: Text(
                    hoTen.trim().isNotEmpty ? hoTen.trim().split(' ').last[0].toUpperCase() : 'U',
                    style: TextStyle(fontWeight: FontWeight.bold, color: isPending ? AppTheme.primary : AppTheme.textSecondary),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(hoTen, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      const SizedBox(height: 2),
                      Text('$chucVu • Thâm niên: $thamNien', style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: statusColor),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),

            // Scores preview
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Điểm Tự Chấm:', style: TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
                        const SizedBox(height: 2),
                        Text(
                          isPending
                              ? '🔒 Đã nộp (Bảo mật)'
                              : isCompleted
                                  ? '$diemTuCham ⭐ / 5.0'
                                  : 'Chưa chấm',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: isPending ? AppTheme.secondary : AppTheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Chuyên Cần IoT:', style: TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
                        const SizedBox(height: 2),
                        Text(
                          '$iotScore ⭐ ($iotRate%)',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.secondary),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            if (isCompleted && item['viTri9Box'] != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.stars_rounded, color: AppTheme.success, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Điểm DSS chốt: ${item['diemQuanLyChot'] ?? 4.5} ⭐ • Xếp loại: ${item['viTri9Box']}',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.success),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Nút hành động
            SizedBox(
              width: double.infinity,
              child: isPending
                  ? ElevatedButton.icon(
                      onPressed: () => _openSubordinateReview(item),
                      icon: const Icon(Icons.rate_review_rounded, size: 16),
                      label: const Text('Thẩm Định & Chấm Điểm Lại'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _openSubordinateReview(item),
                            icon: const Icon(Icons.edit_note_rounded, size: 16),
                            label: Text(isCompleted ? 'Xem Lại' : 'Xem Chi Tiết'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                          ),
                        ),
                        if (isCompleted) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => PdfReportService.exportSubordinateReviewPdf(
                                context: context,
                                evaluation: item,
                                reviewer: widget.user,
                              ),
                              icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
                              label: const Text('Xuất PDF'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.secondary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // VIEW: FORM THẨM ĐỊNH & CHẤM LẠI ĐIỂM DÀNH CHO TRƯỞNG PHÒNG
  // =========================================================================
  Widget _buildManagerGradingFormView() {
    final item = _selectedSubordinate!;
    final hoTen = item['hoTen'] as String? ?? 'Nhân viên';
    final chucVu = item['chucVu'] as String? ?? 'Chuyên viên';
    final thamNien = item['thamNienChiTiet'] as String? ?? '2 năm';
    final nhanXetTuCham = item['nhanXetTuCham'] as String? ?? 'Nhân viên không để lại nhận xét.';
    final iotScore = item['iotDisciplineScore'] ?? 4.8;
    final iotDays = item['iotDays'] ?? 22;
    final iotRate = item['iotRate'] ?? 95.5;

    return Scaffold(
      appBar: AppBar(
        title: Text('Chấm Điểm: $hoTen'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => setState(() => _selectedSubordinate = null),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Thẻ nhân viên + Bằng chứng IoT
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: AppTheme.primary.withValues(alpha: 0.15),
                          child: Text(
                            hoTen.trim().isNotEmpty ? hoTen.trim().split(' ').last[0].toUpperCase() : 'U',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.primary),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(hoTen, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                              const SizedBox(height: 2),
                              Text('$chucVu • Thâm niên: $thamNien', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    const SizedBox(height: 10),

                    // Lời tự nhận xét của nhân sự
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceVariant,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.format_quote_rounded, size: 16, color: AppTheme.primary),
                              SizedBox(width: 6),
                              Text('Lời tự nhận xét của nhân viên:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            nhanXetTuCham,
                            style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: AppTheme.textPrimary),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Kỷ luật chuyên cần IoT
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.secondary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.secondary.withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.fingerprint_rounded, color: AppTheme.secondary, size: 24),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Kỷ luật chuyên cần IoT (Khóa cứng 5.0 ⭐):', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 2),
                                Text(
                                  'Đi làm: $iotDays ngày • Đúng giờ: $iotRate% • Điểm: $iotScore / 5.0 ⭐',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.secondary),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.lock_rounded, size: 16, color: AppTheme.textMuted),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Banner bảo mật điểm tự chấm (Blind Evaluation)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.secondary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.secondary.withValues(alpha: 0.2)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.shield_outlined, size: 20, color: AppTheme.secondary),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Đánh giá độc lập (Blind): Ẩn điểm tự chấm để đảm bảo khách quan.',
                      style: TextStyle(fontSize: 11, color: AppTheme.textPrimary, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // PHẦN 1: THẨM ĐỊNH KPI ĐỊNH LƯỢNG (60%)
            const Row(
              children: [
                Icon(Icons.track_changes_rounded, color: AppTheme.primary, size: 20),
                SizedBox(width: 8),
                Text(
                  '1. Thẩm định KPI (60%)',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ],
            ),
            const SizedBox(height: 10),

            _managerRatingTile(
              title: 'Tiến độ hoàn thành Sprint / Task đúng hạn',
              currentScore: _mgrKpiProgress,
              onChanged: (v) => setState(() => _mgrKpiProgress = v),
            ),
            const SizedBox(height: 8),

            _managerRatingTile(
              title: 'Chất lượng bàn giao & Tỷ lệ lỗi (Defect Rate)',
              currentScore: _mgrKpiQuality,
              onChanged: (v) => setState(() => _mgrKpiQuality = v),
            ),
            const SizedBox(height: 8),

            _managerRatingTile(
              title: 'Đóng góp sáng kiến & Tối ưu quy trình làm việc',
              currentScore: _mgrKpiInitiative,
              onChanged: (v) => setState(() => _mgrKpiInitiative = v),
            ),

            const SizedBox(height: 18),

            // PHẦN 2: THẨM ĐỊNH NĂNG LỰC ASK (40%)
            const Row(
              children: [
                Icon(Icons.psychology_rounded, color: AppTheme.secondary, size: 20),
                SizedBox(width: 8),
                Text(
                  '2. Thẩm định ASK (40%)',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ],
            ),
            const SizedBox(height: 10),

            _managerRatingTile(
              title: 'K (Knowledge - Kiến thức nghiệp vụ & Giải pháp công nghệ)',
              currentScore: _mgrAskKnowledge,
              onChanged: (v) => setState(() => _mgrAskKnowledge = v),
            ),
            const SizedBox(height: 8),

            _managerRatingTile(
              title: 'S (Skill - Kỹ năng chuyên môn thực chiến & Giải quyết vấn đề)',
              currentScore: _mgrAskSkill,
              onChanged: (v) => setState(() => _mgrAskSkill = v),
            ),
            const SizedBox(height: 8),

            _managerRatingTile(
              title: 'A (Attitude - Tính kỷ luật, tinh thần trách nhiệm & Hợp tác)',
              currentScore: _mgrAskAttitude,
              onChanged: (v) => setState(() => _mgrAskAttitude = v),
            ),

            const SizedBox(height: 18),

            // PHẦN 3: BẢNG DỰ TÍNH DSS TỔNG HỢP THEO ĐIỂM QUẢN LÝ
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  const Text(
                    'KẾT QUẢ DSS DỰ KIẾN',
                    style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _calcScoreBox('KPI (60%):', _allMgrCriteriaRated ? '${_calculatedMgrKpiScore.toStringAsFixed(2)} ⭐' : 'Chờ đủ ⭐'),
                      _calcScoreBox('ASK (40%):', _allMgrCriteriaRated ? '${_calculatedMgrAskScore.toStringAsFixed(2)} ⭐' : 'Chờ đủ ⭐'),
                      _calcScoreBox('TỔNG DSS:', _allMgrCriteriaRated ? '${_calculatedMgrCombinedScore.toStringAsFixed(2)} ⭐' : 'Chờ chấm', isBold: true),
                    ],
                  ),
                  const Divider(color: Colors.white24, height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Dự kiến 9-Box: ', style: TextStyle(color: Colors.white70, fontSize: 12)),
                      Text(
                        _calculatedMgr9BoxClassification,
                        style: TextStyle(
                          color: _allMgrCriteriaRated ? Colors.amber : Colors.white60,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // PHẦN 4: NHẬN XÉT CỦA TRƯỞNG PHÒNG
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.rate_review_outlined, color: AppTheme.primary, size: 18),
                        SizedBox(width: 8),
                        Text('Nhận xét của Trưởng phòng', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _mgrCommentController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Nhập nhận xét và đề xuất đào tạo',
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Nút hành động Duyệt
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('ℹ️ Đã gửi yêu cầu chấm lại.'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                      setState(() => _selectedSubordinate = null);
                    },
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                    child: const Text('Trả lại'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _isSubmittingReview ? null : _handleManagerApprove,
                    icon: _isSubmittingReview
                        ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.check_circle_rounded, size: 18),
                    label: const Text('Phê duyệt'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.success,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _calcScoreBox(String label, String value, {bool isBold = false}) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: isBold ? Colors.white : Colors.white70,
            fontSize: isBold ? 15 : 13,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _managerRatingTile({
    required String title,
    required int? currentScore,
    required ValueChanged<int> onChanged,
  }) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, height: 1.3),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.secondary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lock_rounded, size: 10, color: AppTheme.secondary),
                      SizedBox(width: 4),
                      Text(
                        'Điểm NV: Bảo mật',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.secondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text(
                  'Quản lý chấm:',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                ),
                const Spacer(),
                Row(
                  children: List.generate(5, (idx) {
                    final starVal = idx + 1;
                    final isFilled = currentScore != null && starVal <= currentScore;
                    return IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.all(2),
                      constraints: const BoxConstraints(),
                      icon: Icon(
                        isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                        color: isFilled ? Colors.amber : AppTheme.textMuted,
                        size: 26,
                      ),
                      onPressed: () => onChanged(starVal),
                    );
                  }),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: currentScore != null ? AppTheme.primary.withValues(alpha: 0.1) : AppTheme.surfaceVariant,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    currentScore != null ? '$currentScore / 5 ⭐' : 'Chưa chấm',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: currentScore != null ? AppTheme.primary : AppTheme.textMuted,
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

  // =========================================================================
  // VIEW: DANH SÁCH MỤC ĐÁNH GIÁ (CÁ NHÂN)
  // =========================================================================
  Widget _buildEvaluationListView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'HRM KPI DSS WORKFLOW',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const Icon(Icons.assignment_turned_in_rounded, color: Colors.white70, size: 22),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'KỲ ĐÁNH GIÁ CỦA BẠN',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Chọn kỳ đánh giá để xem chi tiết và tự chấm điểm.',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          const Row(
            children: [
              Icon(Icons.folder_open_rounded, color: AppTheme.primary, size: 20),
              SizedBox(width: 8),
              Text(
                'Kỳ đánh giá',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 12),

          _buildPeriodCard(
            title: 'Đánh Giá Hiệu Suất & Năng Lực Quý 4 / 2026',
            status: _isSubmitted ? 'ĐÃ NỘP - CHỜ QUẢN LÝ CHẤM' : 'ĐANG MỞ - CHỜ BẠN TỰ ĐÁNH GIÁ',
            statusColor: _isSubmitted ? AppTheme.primary : AppTheme.success,
            time: '01/10/2026 - 31/12/2026',
            reviewer: widget.user.idVaiTro == 3 ? 'Ban Giám Đốc (BOD)' : 'Trần Quốc Toản (Trưởng Phòng Kỹ Thuật)',
            criteria: '3 KPI (60%) • 3 Năng Lực ASK (40%) • 1 IoT Chuyên Cần',
            isOpen: true,
            isSubmitted: _isSubmitted,
            onTap: () => _showPeriodDetailModal(
              title: 'Đánh Giá Hiệu Suất & Năng Lực Quý 4 / 2026',
              time: '01/10/2026 - 31/12/2026 (Hạn chót: 31/12/2026)',
              reviewer: widget.user.idVaiTro == 3 ? 'Ban Giám Đốc (BOD)' : 'Trần Quốc Toản (Trưởng Phòng Kỹ Thuật)',
              status: _isSubmitted ? 'Đã nộp phiếu tự đánh giá' : 'Đang mở (Chưa nộp)',
              description: 'Đợt đánh giá định kỳ cuối năm toàn doanh nghiệp theo phương pháp DSS kết hợp 60% KPI định lượng và 40% Khung năng lực ASK.',
              isSubmitted: _isSubmitted,
            ),
          ),

          const SizedBox(height: 14),

          _buildPeriodCard(
            title: 'Đánh Giá Năng Lực Định Kỳ 6 Tháng Đầu Năm 2026',
            status: 'ĐÃ DUYỆT & HOÀN TẤT',
            statusColor: const Color(0xFF64748B),
            time: '01/01/2026 - 30/06/2026',
            reviewer: widget.user.idVaiTro == 3 ? 'Ban Giám Đốc (BOD)' : 'Trần Quốc Toản (Trưởng Phòng Kỹ Thuật)',
            criteria: 'Tổng điểm DSS: 4.28 ⭐ / 5.0 (Xếp loại: STARS)',
            isOpen: false,
            isSubmitted: true,
            onTap: () => _showPeriodDetailModal(
              title: 'Đánh Giá Năng Lực Định Kỳ 6 Tháng Đầu Năm 2026',
              time: '01/01/2026 - 30/06/2026 (Đã kết thúc)',
              reviewer: widget.user.idVaiTro == 3 ? 'Ban Giám Đốc (BOD)' : 'Trần Quốc Toản (Trưởng Phòng Kỹ Thuật)',
              status: 'Đã hoàn tất & phê duyệt quyết sách DSS',
              description: 'Kỳ đánh giá đã được Hội đồng và Trưởng phòng phê duyệt chính thức. Bạn đạt xếp hạng STARS.',
              isSubmitted: true,
              isHistory: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodCard({
    required String title,
    required String status,
    required Color statusColor,
    required String time,
    required String reviewer,
    required String criteria,
    required bool isOpen,
    required bool isSubmitted,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isOpen ? AppTheme.primary.withValues(alpha: 0.3) : AppTheme.border,
          width: isOpen ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                    ),
                    child: Text(status, style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Divider(height: 1),
              const SizedBox(height: 10),
              _iconTextRow(Icons.calendar_month_rounded, time),
              const SizedBox(height: 6),
              _iconTextRow(Icons.person_pin_rounded, 'Người chấm: $reviewer'),
              const SizedBox(height: 6),
              _iconTextRow(Icons.tune_rounded, criteria),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isOpen && !isSubmitted ? AppTheme.primary : AppTheme.surfaceVariant,
                    foregroundColor: isOpen && !isSubmitted ? Colors.white : AppTheme.textPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  icon: Icon(isOpen && !isSubmitted ? Icons.edit_calendar_rounded : Icons.visibility_rounded, size: 16),
                  label: Text(isOpen && !isSubmitted ? 'Tham gia' : 'Xem chi tiết'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconTextRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppTheme.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
        ),
      ],
    );
  }

  void _showPeriodDetailModal({
    required String title,
    required String time,
    required String reviewer,
    required String status,
    required String description,
    required bool isSubmitted,
    bool isHistory = false,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            _iconTextRow(Icons.calendar_today_rounded, time),
            const SizedBox(height: 6),
            _iconTextRow(Icons.person_outline_rounded, reviewer),
            const SizedBox(height: 6),
            _iconTextRow(Icons.info_outline_rounded, 'Trạng thái: $status'),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),
            Text(description, style: const TextStyle(fontSize: 13, height: 1.4, color: AppTheme.textSecondary)),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Đóng'),
                  ),
                ),
                if (!isHistory) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        setState(() => _isFillingForm = true);
                      },
                      child: Text(isSubmitted ? 'Chấm Lại Phiếu' : 'Bắt Đầu Chấm'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // VIEW: FORM TỰ ĐÁNH GIÁ CHI TIẾT (CỦA CÁ NHÂN)
  // =========================================================================
  Widget _buildEvaluationFormView() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tự đánh giá KPI & ASK'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => setState(() => _isFillingForm = false),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildIotSyncCard(),
            const SizedBox(height: 16),
            _buildKpiSection(),
            const SizedBox(height: 16),
            _buildAskSection(),
            const SizedBox(height: 16),
            _buildFeedbackSection(),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _isSubmitting ? null : _handleSubmit,
              icon: _isSubmitting
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send_rounded),
              label: Text(_isSubmitting ? 'Đang gửi...' : 'Nộp phiếu'),
              style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildIotSyncCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.secondary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.secondary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.fingerprint_rounded, color: AppTheme.secondary, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Chuyên cần IoT Wokwi (Khóa cứng 5.0 ⭐):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 2),
                Text(
                  '$_iotDays ngày làm việc • Đi đúng giờ: $_iotRate% • Điểm: $_iotDisciplineScore / 5.0 ⭐',
                  style: const TextStyle(fontSize: 12, color: AppTheme.secondary, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const Icon(Icons.lock_rounded, size: 16, color: AppTheme.textMuted),
        ],
      ),
    );
  }

  Widget _buildKpiSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('1. Chỉ tiêu KPI (60%)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
        const SizedBox(height: 8),
        _ratingTile('Tiến độ hoàn thành Sprint / Task đúng hạn', _kpiProgress, (v) => setState(() => _kpiProgress = v)),
        const SizedBox(height: 8),
        _ratingTile('Chất lượng bàn giao & Tỷ lệ lỗi (Defect Rate)', _kpiQuality, (v) => setState(() => _kpiQuality = v)),
        const SizedBox(height: 8),
        _ratingTile('Đóng góp sáng kiến & Tối ưu quy trình làm việc', _kpiInitiative, (v) => setState(() => _kpiInitiative = v)),
      ],
    );
  }

  Widget _buildAskSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('2. Năng lực ASK (40%)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
        const SizedBox(height: 8),
        _ratingTile('K - Kiến thức nghiệp vụ & Giải pháp công nghệ', _askKnowledge, (v) => setState(() => _askKnowledge = v)),
        const SizedBox(height: 8),
        _ratingTile('S - Kỹ năng chuyên môn thực chiến & Giải quyết vấn đề', _askSkill, (v) => setState(() => _askSkill = v)),
        const SizedBox(height: 8),
        _ratingTile('A - Tính kỷ luật, tinh thần trách nhiệm & Hợp tác', _askAttitude, (v) => setState(() => _askAttitude = v)),
      ],
    );
  }

  Widget _ratingTile(String title, int? currentVal, ValueChanged<int> onChanged) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                Text(
                  currentVal != null ? '$currentVal / 5 ⭐' : 'Chưa chọn',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: currentVal != null ? AppTheme.primary : AppTheme.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(5, (idx) {
                final starVal = idx + 1;
                final isSelected = currentVal != null && starVal <= currentVal;
                return IconButton(
                  icon: Icon(
                    isSelected ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: isSelected ? Colors.amber : AppTheme.textMuted,
                    size: 28,
                  ),
                  onPressed: () => onChanged(starVal),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedbackSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('3. Tự nhận xét & nguyện vọng', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 10),
            TextField(
              controller: _feedbackController,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Nhập thành tích và định hướng'),
            ),
          ],
        ),
      ),
    );
  }
}
