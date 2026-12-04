import 'package:material_ui/material_ui.dart';

import '../models/nhan_vien.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  final NhanVien? user;
  final bool isExecutive;
  final bool showAppBar;
  final VoidCallback? onLogout;

  const SettingsScreen({
    super.key,
    this.user,
    this.isExecutive = false,
    this.showAppBar = true,
    this.onLogout,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final ApiService _api = ApiService();
  late final TextEditingController _urlController;

  // Trạng thái kiểm tra kết nối Backend
  bool _isTesting = false;
  String? _testResult;
  bool _testSuccess = false;

  // Tùy chọn thông báo cá nhân
  bool _notifyKpiDeadline = true;
  bool _notifyDssResult = true;
  bool _notifyIotAttendance = true;

  // Tùy chọn thông báo cho Quản lý & BOD
  bool _notifySubordinateSubmit = true;
  bool _notifyTeamAttendanceAlert = true;

  // Tùy chọn thông báo cho BOD
  bool _notifyAiRiskAnomaly = true;

  // Tùy chọn bảo mật
  bool _biometricAuth = true;
  bool _rememberAccount = true;

  // Cấu hình tham số DSS (Dành cho BOD)
  int _dssRatioOption = 0; // 0: 60/40 (Chuẩn), 1: 70/30 (KPI cao), 2: 50/50 (Cân bằng)

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: _api.baseUrl);
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  bool get _isExecutive =>
      widget.isExecutive ||
      widget.user?.idVaiTro == 1 ||
      widget.user?.idVaiTro == 2 ||
      widget.user?.tenDangNhap.toLowerCase() == 'bgd' ||
      widget.user?.tenDangNhap.toLowerCase() == 'admin';

  bool get _isManager =>
      widget.user?.idVaiTro == 3 ||
      widget.user?.tenDangNhap.toLowerCase().contains('tp') == true;

  String _getDeptName(int? id) {
    switch (id) {
      case 1:
        return 'Khối Công Nghệ Thông Tin';
      case 2:
        return 'Khối Kinh Doanh & Tiếp Thị';
      case 3:
        return 'Khối Nhân Sự & Hành Chính';
      default:
        return 'Khối Kỹ Thuật';
    }
  }

  String _getRoleTitle() {
    if (_isExecutive) return 'Ban Giám Đốc (BOD)';
    if (_isManager) return 'Trưởng Phòng Bộ Phận';
    return 'Nhân Viên Chính Thức';
  }

  Color _getRoleColor() {
    if (_isExecutive) return Colors.amber.shade700;
    if (_isManager) return AppTheme.secondary;
    return AppTheme.primary;
  }

  // =========================================================================
  // XỬ LÝ KẾT NỐI BACKEND (DÀNH CHO ADMIN / BOD / TRƯỚC ĐĂNG NHẬP)
  // =========================================================================
  void _saveUrl() {
    final url = _urlController.text.trim();
    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Nhập địa chỉ server.'),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    _api.setBaseUrl(url);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ Đã lưu server: $url'),
        backgroundColor: AppTheme.success,
      ),
    );
  }

  Future<void> _testConnection() async {
    _saveUrl();
    setState(() {
      _isTesting = true;
      _testResult = null;
    });

    final res = await _api.testConnection();

    if (mounted) {
      setState(() {
        _isTesting = false;
        _testSuccess = res['success'] as bool? ?? false;
        _testResult = res['message'] as String? ?? '';
      });
    }
  }

  void _setPreset(String preset) {
    _urlController.text = preset;
    _saveUrl();
  }

  // =========================================================================
  // HỘP THOẠI ĐỔI MẬT KHẨU
  // =========================================================================
  void _showChangePasswordDialog() {
    final oldPassController = TextEditingController();
    final newPassController = TextEditingController();
    final confirmPassController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.lock_reset_rounded, color: AppTheme.primary),
            SizedBox(width: 8),
            Text('Đổi mật khẩu', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: oldPassController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Mật khẩu hiện tại',
                  prefixIcon: Icon(Icons.key_rounded, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newPassController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Mật khẩu mới',
                  prefixIcon: Icon(Icons.lock_outline_rounded, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmPassController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Xác nhận mật khẩu mới',
                  prefixIcon: Icon(Icons.check_circle_outline_rounded, size: 20),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              final newP = newPassController.text.trim();
              final confP = confirmPassController.text.trim();
              if (newP.isEmpty || confP.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('⚠️ Nhập đủ mật khẩu mới.'),
                    backgroundColor: AppTheme.warning,
                  ),
                );
                return;
              }
              if (newP != confP) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('⚠️ Mật khẩu xác nhận không khớp.'),
                    backgroundColor: AppTheme.danger,
                  ),
                );
                return;
              }
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('✅ Đổi mật khẩu thành công.'),
                  backgroundColor: AppTheme.success,
                ),
              );
            },
            child: const Text('Cập nhật'),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // HỘP THOẠI QUY CHẾ KPI & ASK
  // =========================================================================
  void _showKpiAskPolicyDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.menu_book_rounded, color: AppTheme.primary),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Quy Chế Đánh Giá KPI & ASK',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Công thức tổng hợp DSS:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primary),
              ),
              SizedBox(height: 4),
              Text(
                'Điểm Tổng = (60% × Điểm KPI Định Lượng) + (40% × Năng Lực ASK)',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              Divider(height: 16),
              Text(
                '1. Khối KPI Định Lượng (Trọng số 60%):',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              SizedBox(height: 4),
              Text(
                '• Tiến độ bàn giao Sprint / Task đúng hạn.\n'
                '• Chất lượng bàn giao & tỷ lệ phát sinh lỗi.\n'
                '• Sáng kiến cải tiến quy trình công việc.\n'
                '• Điểm chuyên cần tự động từ máy chấm công IoT (Khóa cứng 5.0⭐).',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4),
              ),
              SizedBox(height: 10),
              Text(
                '2. Khối Năng Lực ASK (Trọng số 40%):',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              SizedBox(height: 4),
              Text(
                '• K (Knowledge - Kiến thức): Am hiểu quy trình nghiệp vụ.\n'
                '• S (Skill - Kỹ năng): Tay nghề chuyên môn & giải quyết bài toán khó.\n'
                '• A (Attitude - Thái độ): Tính kỷ luật, tinh thần làm việc nhóm và chủ động.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4),
              ),
              Divider(height: 16),
              Text(
                '3. Ma trận nhân tài 9-Box:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              SizedBox(height: 4),
              Text(
                'Sau khi Quản lý duyệt phiếu, thuật toán DSS tự động định vị nhân sự vào 9 ô ma trận (Ngôi sao, Trụ cột, Tiềm năng, Cần cải thiện) để đề xuất chế độ đãi ngộ, thăng chức hoặc kế hoạch đào tạo PIP phù hợp.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đã Hiểu'),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // HỘP THOẠI QUY CHUẨN CHẤM CÔNG IOT
  // =========================================================================
  void _showIotRegulationsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.timer_rounded, color: AppTheme.secondary),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Quy Chuẩn Chấm Công IoT',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '1. Khung giờ làm việc chuẩn:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              SizedBox(height: 4),
              Text(
                '• Check-in ca sáng: Trước 08:30 (Đúng giờ). Sau 08:30 tính đi muộn.\n'
                '• Check-out ca chiều: Sau 17:30.\n'
                '• Dung sai trễ cho phép: 10 phút (từ 08:30 đến 08:40).',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4),
              ),
              Divider(height: 16),
              Text(
                '2. Cơ chế trừ điểm kỷ luật:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              SizedBox(height: 4),
              Text(
                '• Điểm chuyên cần khởi tạo: 5.0 / 5.0 điểm.\n'
                '• Đi muộn: Trừ 0.2 điểm / lần vi phạm.\n'
                '• Nghỉ không phép: Trừ 1.0 điểm / ngày.\n'
                '• Nghỉ có phép hợp lệ: Không trừ điểm chuyên cần.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4),
              ),
              Divider(height: 16),
              Text(
                '3. Bảo mật & Chống can thiệp:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              SizedBox(height: 4),
              Text(
                'Dữ liệu từ trạm IoT ESP32 được mã hóa và đồng bộ tự động vào phiếu KPI. Cột điểm chuyên cần được khóa cứng chống chỉnh sửa thủ công để đảm bảo tính khách quan.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đã Rõ'),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // HỘP THOẠI LIÊN HỆ PHÒNG NHÂN SỰ
  // =========================================================================
  void _showSupportContactDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.headset_mic_rounded, color: AppTheme.primary),
            SizedBox(width: 8),
            Text('Hỗ Trợ Nhân Sự & Kỹ Thuật', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mọi thắc mắc về quy chế KPI, biểu mẫu đánh giá hoặc lỗi ứng dụng, vui lòng liên hệ:', style: TextStyle(fontSize: 13)),
            SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.phone_rounded, size: 18, color: AppTheme.primary),
                SizedBox(width: 8),
                Text('Hotline: 1900 6868 (Nhánh 102)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              ],
            ),
            SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.email_rounded, size: 18, color: AppTheme.primary),
                SizedBox(width: 8),
                Text('Email: hr-support@company.com', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              ],
            ),
            SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.business_rounded, size: 18, color: AppTheme.primary),
                SizedBox(width: 8),
                Text('Địa điểm: P.402 - Khối Nhân Sự & Hành Chính', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              ],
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
  }

  @override
  Widget build(BuildContext context) {
    final content = SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Thẻ hồ sơ người dùng (User Profile Summary Card)
          if (widget.user != null) _buildUserProfileCard(),
          if (widget.user == null) _buildPreLoginCard(),

          const SizedBox(height: 16),

          // 2. Nhóm Bảo Mật & Tài Khoản (Dành cho tất cả vai trò)
          _buildSecuritySection(),

          const SizedBox(height: 16),

          // 3. Nhóm Tùy Chọn Thông Báo (Tùy biến theo vai trò: Nhân viên, Quản lý, BOD)
          _buildNotificationSection(),

          const SizedBox(height: 16),

          // 4. Nhóm Quy Chế & Trợ Giúp (Dành cho tất cả nhân sự)
          _buildPolicyAndHelpSection(),

          // 5. CẤU HÌNH THAM SỐ CHIẾN LƯỢC DSS (CHỈ DÀNH CHO BAN GIÁM ĐỐC)
          if (_isExecutive) ...[
            const SizedBox(height: 16),
            _buildExecutiveDssConfigSection(),
          ],

          // 6. CẤU HÌNH HẠ TẦNG KỸ THUẬT (CHỈ DÀNH CHO BOD / ADMIN / TRƯỚC ĐĂNG NHẬP)
          if (_isExecutive || widget.user == null || widget.user?.tenDangNhap.toLowerCase() == 'admin') ...[
            const SizedBox(height: 16),
            _buildTechnicalBackendSection(),
          ],

          const SizedBox(height: 20),

          // 7. Thông tin ứng dụng & Nút Đăng Xuất
          _buildFooterSection(),
        ],
      ),
    );

    if (widget.showAppBar) {
      return Scaffold(
        appBar: AppBar(title: const Text('Cài đặt')),
        body: content,
      );
    }
    return content;
  }

  // =========================================================================
  // 1. THẺ HỒ SƠ NGƯỜI DÙNG (PROFILE HEADER)
  // =========================================================================
  Widget _buildUserProfileCard() {
    final u = widget.user!;
    final roleColor = _getRoleColor();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _isExecutive
              ? [const Color(0xFF0F172A), Colors.amber.shade900]
              : [AppTheme.primary, const Color(0xFF1E40AF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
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
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.white,
                child: Text(
                  u.initials,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: roleColor,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      u.hoTen,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${u.tenDangNhap} • ${u.email}',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _getRoleTitle(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Mã NV: #${u.idNhanVien.toString().padLeft(4, '0')}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.corporate_fare_rounded, color: Colors.white70, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _getDeptName(u.idPhongBan),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  'Thâm niên: ${u.namTaiCongTy} năm',
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreLoginCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.3)),
      ),
      child: const Row(
        children: [
          Icon(Icons.settings_suggest_rounded, color: AppTheme.primary, size: 28),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cấu hình máy chủ',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                SizedBox(height: 2),
                Text(
                  'Nhập địa chỉ server trước khi đăng nhập.',
                  style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 2. NHÓM BẢO MẬT & ĐĂNG NHẬP
  // =========================================================================
  Widget _buildSecuritySection() {
    return Card(
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.shield_outlined, color: AppTheme.primary, size: 20),
                SizedBox(width: 8),
                Text(
                  'Bảo Mật & Tài Khoản',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.password_rounded, color: AppTheme.textSecondary),
              title: const Text('Đổi mật khẩu tài khoản', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              subtitle: const Text('Nên cập nhật định kỳ 90 ngày', style: TextStyle(fontSize: 11)),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppTheme.textMuted),
              onTap: _showChangePasswordDialog,
            ),
            const Divider(height: 1),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.fingerprint_rounded, color: AppTheme.textSecondary),
              title: const Text('Đăng nhập sinh trắc học', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              subtitle: const Text('Xác thực vân tay / Face ID khi mở app', style: TextStyle(fontSize: 11)),
              value: _biometricAuth,
              onChanged: (val) {
                setState(() => _biometricAuth = val);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(val ? '✅ Đã kích hoạt đăng nhập sinh trắc học' : 'ℹ️ Đã tắt đăng nhập sinh trắc học'),
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
            ),
            const Divider(height: 1),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.lock_clock_rounded, color: AppTheme.textSecondary),
              title: const Text('Tự động ghi nhớ phiên đăng nhập', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              subtitle: const Text('Duy trì đăng nhập an toàn trong 30 ngày', style: TextStyle(fontSize: 11)),
              value: _rememberAccount,
              onChanged: (val) => setState(() => _rememberAccount = val),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // 3. NHÓM TÙY CHỌN THÔNG BÁO (PHÂN QUYỀN RBAC)
  // =========================================================================
  Widget _buildNotificationSection() {
    return Card(
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.notifications_active_outlined, color: AppTheme.primary, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Tùy Chọn Thông Báo (Push)',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _getRoleTitle(),
                    style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppTheme.primary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Cấu hình thông báo gửi về thiết bị phù hợp với trách nhiệm công việc của bạn.',
              style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 8),

            // Thông báo cá nhân
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.event_note_rounded, color: AppTheme.textSecondary),
              title: const Text('Hạn chót tự đánh giá KPI', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              subtitle: const Text('Nhắc nhở nộp phiếu trước khi hết hạn kỳ đánh giá', style: TextStyle(fontSize: 11)),
              value: _notifyKpiDeadline,
              onChanged: (val) => setState(() => _notifyKpiDeadline = val),
            ),
            const Divider(height: 1),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.assignment_turned_in_rounded, color: AppTheme.textSecondary),
              title: const Text('Kết quả duyệt & Báo cáo DSS', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              subtitle: const Text('Thông báo ngay khi Quản lý duyệt và có vị trí 9-Box', style: TextStyle(fontSize: 11)),
              value: _notifyDssResult,
              onChanged: (val) => setState(() => _notifyDssResult = val),
            ),
            const Divider(height: 1),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.access_time_filled_rounded, color: AppTheme.textSecondary),
              title: const Text('Nhắc nhở chấm công IoT', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              subtitle: const Text('Nhắc check-in trước 08:30 sáng và check-out chiều', style: TextStyle(fontSize: 11)),
              value: _notifyIotAttendance,
              onChanged: (val) => setState(() => _notifyIotAttendance = val),
            ),

            // DÀNH CHO TRƯỞNG PHÒNG VÀ BAN GIÁM ĐỐC
            if (_isManager || _isExecutive) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.secondary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  '👔 THÔNG BÁO QUẢN LÝ PHÒNG BAN',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppTheme.secondary),
                ),
              ),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.pending_actions_rounded, color: AppTheme.secondary),
                title: const Text('Phiếu cấp dưới chờ duyệt', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                subtitle: const Text('Thông báo khi có nhân sự vừa nộp tự đánh giá', style: TextStyle(fontSize: 11)),
                value: _notifySubordinateSubmit,
                onChanged: (val) => setState(() => _notifySubordinateSubmit = val),
              ),
              const Divider(height: 1),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.warning_amber_rounded, color: AppTheme.secondary),
                title: const Text('Cảnh báo kỷ luật chuyên cần đội ngũ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                subtitle: const Text('Cảnh báo khi nhân sự đi muộn hoặc vắng mặt nhiều ngày', style: TextStyle(fontSize: 11)),
                value: _notifyTeamAttendanceAlert,
                onChanged: (val) => setState(() => _notifyTeamAttendanceAlert = val),
              ),
            ],

            // DÀNH RIÊNG CHO BAN GIÁM ĐỐC (BOD)
            if (_isExecutive) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  '👑 THÔNG BÁO CHIẾN LƯỢC BAN GIÁM ĐỐC',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.amber),
                ),
              ),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.psychology_rounded, color: Colors.amber),
                title: const Text('Cảnh báo AI: Rủi ro nghỉ việc & Lệch điểm', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                subtitle: const Text('Thông báo tức thời khi phát hiện nguy cơ nhân tài rời bỏ hoặc trù dập', style: TextStyle(fontSize: 11)),
                value: _notifyAiRiskAnomaly,
                onChanged: (val) => setState(() => _notifyAiRiskAnomaly = val),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // 4. NHÓM QUY CHẾ DOANH NGHIỆP & HỖ TRỢ
  // =========================================================================
  Widget _buildPolicyAndHelpSection() {
    return Card(
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.help_outline_rounded, color: AppTheme.primary, size: 20),
                SizedBox(width: 8),
                Text(
                  'Quy Chế Doanh Nghiệp & Trợ Giúp',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.menu_book_rounded, color: AppTheme.textSecondary),
              title: const Text('Quy chế tính điểm KPI & Khung ASK', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              subtitle: const Text('Công thức 60/40, thang đo 1-5 sao và tiêu chí', style: TextStyle(fontSize: 11)),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppTheme.textMuted),
              onTap: _showKpiAskPolicyDialog,
            ),
            const Divider(height: 1),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.punch_clock_rounded, color: AppTheme.textSecondary),
              title: const Text('Quy chuẩn chấm công IoT & Kỷ luật', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              subtitle: const Text('Khung giờ 08:30, mức phạt đi muộn và khóa điểm', style: TextStyle(fontSize: 11)),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppTheme.textMuted),
              onTap: _showIotRegulationsDialog,
            ),
            const Divider(height: 1),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.headset_mic_rounded, color: AppTheme.textSecondary),
              title: const Text('Trung tâm hỗ trợ HR & Kỹ thuật', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              subtitle: const Text('Hotline nội bộ 1900 6868 • Email hỗ trợ', style: TextStyle(fontSize: 11)),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppTheme.textMuted),
              onTap: _showSupportContactDialog,
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // 5. CẤU HÌNH THAM SỐ CHIẾN LƯỢC DSS (CHỈ BAN GIÁM ĐỐC)
  // =========================================================================
  Widget _buildExecutiveDssConfigSection() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.amber.shade300, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.analytics_rounded, color: Colors.amber, size: 20),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tham số chiến lược DSS',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: AppTheme.textPrimary),
                      ),
                      Text(
                        'Quyền hạn: Ban Giám Đốc',
                        style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            const Text(
              'Tỷ trọng điểm DSS:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('60% KPI + 40% ASK (Chuẩn)'),
                  selected: _dssRatioOption == 0,
                  onSelected: (val) {
                    if (val) {
                      setState(() => _dssRatioOption = 0);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('✅ Đã chọn Tỷ trọng: 60% KPI Định lượng + 40% Năng lực ASK')),
                      );
                    }
                  },
                ),
                ChoiceChip(
                  label: const Text('70% KPI + 30% ASK (Ưu tiên kết quả)'),
                  selected: _dssRatioOption == 1,
                  onSelected: (val) {
                    if (val) {
                      setState(() => _dssRatioOption = 1);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('✅ Đã chọn Tỷ trọng: 70% KPI Định lượng + 30% Năng lực ASK')),
                      );
                    }
                  },
                ),
                ChoiceChip(
                  label: const Text('50% KPI + 50% ASK (Cân bằng)'),
                  selected: _dssRatioOption == 2,
                  onSelected: (val) {
                    if (val) {
                      setState(() => _dssRatioOption = 2);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('✅ Đã chọn Tỷ trọng: 50% KPI Định lượng + 50% Năng lực ASK')),
                      );
                    }
                  },
                ),
              ],
            ),

            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),

            const Text(
              'Ngưỡng phân loại Ma trận 9-Box toàn công ty:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _thresholdBox('🌟 Ngôi Sao', '≥ 4.5 ⭐', Colors.green),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _thresholdBox('💼 Trụ Cột', '≥ 3.5 ⭐', Colors.blue),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _thresholdBox('⚠️ Cần Cải Thiện', '< 2.5 ⭐', Colors.orange),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _thresholdBox(String title, String val, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Text(title, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 2),
          Text(val, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }

  // =========================================================================
  // 6. CẤU HÌNH HẠ TẦNG KỸ THUẬT (CHỈ BOD / ADMIN / DEMO)
  // =========================================================================
  Widget _buildTechnicalBackendSection() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.dns_rounded, color: AppTheme.primary, size: 20),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Cấu Hình Hạ Tầng Kỹ Thuật',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                      ),
                      Text(
                        'Dành cho Quản Trị Viên & Báo Cáo Hội Đồng',
                        style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            TextField(
              controller: _urlController,
              decoration: const InputDecoration(
                labelText: 'Địa chỉ Backend Spring Boot',
                hintText: 'http://10.0.2.2:8089',
                prefixIcon: Icon(Icons.link_rounded),
              ),
            ),
            const SizedBox(height: 10),

            const Text(
              'Gợi ý cấu hình nhanh theo môi trường chạy:',
              style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 6),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.phone_android_rounded, size: 14),
                  label: const Text('Android Emulator (10.0.2.2)'),
                  onPressed: () => _setPreset('http://10.0.2.2:8089'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.computer_rounded, size: 14),
                  label: const Text('Localhost (Web / Desktop)'),
                  onPressed: () => _setPreset('http://localhost:8089'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.wifi_rounded, size: 14),
                  label: const Text('Máy Thật Wifi (192.168.1.x)'),
                  onPressed: () => _setPreset('http://192.168.1.100:8089'),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Nút Lưu & Test
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _saveUrl,
                    icon: const Icon(Icons.save_rounded, size: 16),
                    label: const Text('Lưu'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isTesting ? null : _testConnection,
                    icon: _isTesting
                        ? const SizedBox(
                            height: 14,
                            width: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.wifi_find_rounded, size: 16),
                    label: const Text('Kiểm tra'),
                  ),
                ),
              ],
            ),

            if (_testResult != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _testSuccess ? AppTheme.success.withValues(alpha: 0.1) : AppTheme.danger.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _testSuccess ? AppTheme.success : AppTheme.danger),
                ),
                child: Row(
                  children: [
                    Icon(
                      _testSuccess ? Icons.check_circle_rounded : Icons.error_rounded,
                      color: _testSuccess ? AppTheme.success : AppTheme.danger,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _testResult!,
                        style: TextStyle(
                          fontSize: 12,
                          color: _testSuccess ? AppTheme.success : AppTheme.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Kiến trúc 4 tầng phục vụ giảng viên hỏi đồ án
            const Text(
              'Kiến trúc 4 tầng phục vụ Hội đồng bảo vệ:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            _archRow('Client Nền Tảng:', 'Flutter 3.x • Material 3'),
            _archRow('Core Backend:', 'Spring Boot 3.x (Cổng 8089)'),
            _archRow('AI Microservice:', 'Python FastAPI (Cổng 8000)'),
            _archRow('Cơ Sở Dữ Liệu:', 'Microsoft SQL Server (Cổng 1433)'),
            _archRow('Trạm Chấm Công:', 'Mô phỏng ESP32 IoT (Wokwi)'),
          ],
        ),
      ),
    );
  }

  Widget _archRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // 7. FOOTER & ĐĂNG XUẤT
  // =========================================================================
  Widget _buildFooterSection() {
    return Column(
      children: [
        const Text(
          'HRM KPI DSS Enterprise Edition • v2.4.0',
          style: TextStyle(fontSize: 11, color: AppTheme.textMuted, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 2),
        const Text(
          'Hệ thống Hỗ trợ ra quyết định & Quản trị nhân sự theo chuẩn RBAC',
          style: TextStyle(fontSize: 10, color: AppTheme.textMuted),
        ),
        const SizedBox(height: 16),
        if (widget.onLogout != null)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Xác Nhận Đăng Xuất'),
                    content: const Text('Bạn có chắc chắn muốn đăng xuất khỏi hệ thống không?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          widget.onLogout?.call();
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
                        child: const Text('Đăng Xuất'),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.logout_rounded, color: AppTheme.danger, size: 18),
              label: const Text('Đăng Xuất Khỏi Tài Khoản', style: TextStyle(color: AppTheme.danger, fontWeight: FontWeight.bold)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppTheme.danger),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
      ],
    );
  }
}
