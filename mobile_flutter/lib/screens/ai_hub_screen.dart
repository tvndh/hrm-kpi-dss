import 'package:material_ui/material_ui.dart';

import '../models/nhan_vien.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class AiHubScreen extends StatefulWidget {
  final NhanVien currentUser;
  const AiHubScreen({super.key, required this.currentUser});

  @override
  State<AiHubScreen> createState() => _AiHubScreenState();
}

class _AiHubScreenState extends State<AiHubScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _api = ApiService();
  late TabController _tabController;
  bool _isLoading = true;

  // AI 1 Data
  List<Map<String, dynamic>> _aiRisks = [];

  // AI 2 Data
  Map<String, dynamic>? _trainingData;

  // AI 3 Data
  List<Map<String, dynamic>> _anomalies = [];

  // AI 4 Data
  Map<String, dynamic>? _moraleData;
  final TextEditingController _feedbackController = TextEditingController(
    text: 'Quản lý luôn lắng nghe và hỗ trợ nhiệt tình, nhưng các đợt phát hành gần đây khối lượng công việc tăng cao gây áp lực.',
  );
  Map<String, dynamic>? _sentimentTestResult;
  bool _isAnalyzingSentiment = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadAllAiData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _feedbackController.dispose();
    super.dispose();
  }

  Future<void> _loadAllAiData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _api.getAllAiRisks(),
        _api.getTrainingRecommendations(widget.currentUser.idNhanVien),
        _api.getAnomalies(),
        _api.getSentimentMoraleReport(),
      ]);

      if (mounted) {
        setState(() {
          _aiRisks =
              (results[0] as List?)
                  ?.map((e) => Map<String, dynamic>.from(e as Map))
                  .toList() ??
              [];
          _trainingData = results[1] is Map
              ? Map<String, dynamic>.from(results[1] as Map)
              : null;
          _anomalies =
              (results[2] as List?)
                  ?.map((e) => Map<String, dynamic>.from(e as Map))
                  .toList() ??
              [];
          _moraleData = results[3] is Map
              ? Map<String, dynamic>.from(results[3] as Map)
              : null;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _testSentiment() async {
    final text = _feedbackController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isAnalyzingSentiment = true);
    final res = await _api.analyzeSentiment(text, widget.currentUser.hoTen);
    if (mounted) {
      setState(() {
        _isAnalyzingSentiment = false;
        _sentimentTestResult = res;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🤖 Trung tâm AI'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Làm mới',
            onPressed: _loadAllAiData,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textMuted,
          indicatorColor: AppTheme.primary,
          indicatorWeight: 3,
          tabs: const [
            Tab(text: '1. Nghỉ Việc (RF)'),
            Tab(text: '2. Đào Tạo (KNN)'),
            Tab(text: '3. Thiên Vị (IF)'),
            Tab(text: '4. Cảm Xúc (NLP)'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildTurnoverTab(),
                _buildTrainingTab(),
                _buildAnomalyTab(),
                _buildSentimentTab(),
              ],
            ),
    );
  }

  // ================= TAB 1: AI DỰ ĐOÁN NGHỈ VIỆC =================
  Widget _buildTurnoverTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: const Color(0xFFEFF6FF),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(
                  Icons.smart_toy_rounded,
                  color: AppTheme.primary,
                  size: 36,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Thuật toán Random Forest Classifier',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Dự báo nguy cơ nghỉ việc từ KPI, khoảng cách và lương.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Nhân sự nguy cơ nghỉ việc:',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
        const SizedBox(height: 8),
        ..._aiRisks.map((item) {
          final isHigh =
              (item['mucDoCanhBao'] ?? '').toString().toUpperCase() == 'HIGH';
          final color = isHigh ? AppTheme.danger : AppTheme.warning;

          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(
              side: BorderSide(color: color.withValues(alpha: 0.3)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        item['hoTen']?.toString() ??
                            'Nhân viên #${item['idNhanVien']}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${item['tyLeRuiRo']}% ${item['mucDoCanhBao']}',
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Nguyên nhân AI nhận diện: ${item['nguyenNhanChinh'] ?? ""}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  // ================= TAB 2: AI GỢI Ý ĐÀO TẠO (KNN) =================
  Widget _buildTrainingTab() {
    final recs = (_trainingData?['recommendations'] as List<dynamic>?) ?? [];
    final gap =
        _trainingData?['competencyGap'] ?? 'Năng lực lãnh đạo & Quản trị';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: const Color(0xFFF0FDF4),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: const [
                    Icon(
                      Icons.school_rounded,
                      color: AppTheme.success,
                      size: 28,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Khuyến Nghị Khóa Học K-Nearest Neighbors (KNN)',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Khoảng trống năng lực (Competency Gap): $gap',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'AI phân tích những nhân sự có cùng chức vụ đã nâng bậc thành công để gợi ý khóa học:',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Khóa đào tạo đề xuất:',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
        const SizedBox(height: 8),
        ...recs.map((r) {
          final rate = r['tiLePhuHop'] ?? 90.0;
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          r['khoaHoc']?.toString() ?? 'Khóa học',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.success.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Khớp $rate%',
                          style: const TextStyle(
                            color: AppTheme.success,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Thời lượng: ${r['thoiLuong'] ?? "24 giờ"} • Hình thức: ${r['hinhThuc'] ?? "Online"}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Đã đăng ký khóa ${r['khoaHoc']}.',
                            ),
                            backgroundColor: AppTheme.success,
                          ),
                        );
                      },
                      icon: const Icon(Icons.bookmark_add_outlined, size: 16),
                      label: const Text('Đăng ký'),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  // ================= TAB 3: AI CẢNH BÁO THIÊN VỊ (ISOLATION FOREST) =================
  Widget _buildAnomalyTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: const Color(0xFFFEF2F2),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: const [
                Icon(Icons.flag_rounded, color: AppTheme.danger, size: 32),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Phát Hiện Dị Biệt (Isolation Forest)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Tự động cắm Cờ Đỏ (Red Flag) khi điểm quản lý chấm chênh lệch bất thường so với dữ liệu thực tế (ưu ái hoặc trù dập).',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Cảnh báo bất thường:',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
        const SizedBox(height: 8),
        ..._anomalies.map((anom) {
          final isOver = anom['loaiBatThuong'] == 'OVER_RATED';
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              side: const BorderSide(color: AppTheme.danger, width: 1.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '🚩 ${anom['hoTen']} (${anom['phongBan'] ?? "Phòng ban"})',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: AppTheme.danger,
                        ),
                      ),
                      Text(
                        isOver ? 'Ưu ái (Over-rated)' : 'Trù dập (Under-rated)',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: Colors.orange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Text(
                          'Quản lý chấm: ${anom['diemQuanLy']} / 5.0',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Text('vs'),
                        Text(
                          'Thực tế: ${anom['hieuSuatThucTe']} / 5.0',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    anom['canhBao']?.toString() ?? 'Chưa rõ',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  // ================= TAB 4: AI CẢM XÚC 360 & MORALE (NLP) =================
  Widget _buildSentimentTab() {
    final moraleScore = _moraleData?['companyMoraleScore'] ?? 8.2;
    final posRate = _moraleData?['positiveRate'] ?? 76.5;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Morale Overview
        Card(
          color: const Color(0xFFFAF5FF),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.purple.withValues(alpha: 0.2),
                  child: Text(
                    '$moraleScore',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: Colors.purple,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Chỉ Số Năng Lượng Doanh Nghiệp (Morale)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        'Tỷ lệ tích cực: $posRate% • Cảnh báo Burnout: ${_moraleData?['burnoutAlerts'] ?? 2}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Live Sentiment Analyzer Tester
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Kiểm tra cảm xúc (NLP):',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _feedbackController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Nhập nhận xét cần phân tích',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: _isAnalyzingSentiment ? null : _testSentiment,
                  icon: const Icon(Icons.analytics_rounded),
                  label: _isAnalyzingSentiment
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Phân tích'),
                ),
                if (_sentimentTestResult != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Sắc thái: ${_sentimentTestResult!['sacThai']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              'Điểm: ${_sentimentTestResult!['diemCamXuc']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Đánh giá AI: ${_sentimentTestResult!['danhGia']}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
