import 'package:material_ui/material_ui.dart';

import '../models/nhan_vien.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'settings_screen.dart';

class LoginScreen extends StatefulWidget {
  final Function(NhanVien user) onLoginSuccess;

  const LoginScreen({super.key, required this.onLoginSuccess});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameController = TextEditingController(text: 'nv01');
  final _passwordController = TextEditingController(text: '123456');
  bool _obscurePassword = true;
  bool _isLoading = false;
  final ApiService _api = ApiService();

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    if (username.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nhập tài khoản và mật khẩu.'),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Thử xác thực trực tiếp qua Backend API /api/auth/login
      String? quickRole;
      if (username.toLowerCase() == 'admin') quickRole = 'ADMIN';
      if (username.toLowerCase() == 'bgd' ||
          username.toLowerCase() == 'giamdoc') {
        quickRole = 'GIAM_DOC';
      }
      if (username.toLowerCase() == 'truongphong') quickRole = 'TRUONG_PHONG';

      final loginResult = await _api.login(
        username,
        password,
        quickRole: quickRole,
      );
      if (loginResult['success'] == true && loginResult['user'] != null) {
        widget.onLoginSuccess(loginResult['user'] as NhanVien);
        return;
      }

      // 2. Dự phòng: Kiểm tra danh sách nhân sự nếu login API trả về lỗi hoặc chế độ offline
      final employees = await _api.getAllEmployees();
      final user = employees.firstWhere(
        (e) => e.tenDangNhap.toLowerCase() == username.toLowerCase(),
        orElse: () {
          if (username.toLowerCase() == 'bgd' ||
              username.toLowerCase() == 'giamdoc') {
            return NhanVien(
              idNhanVien: 888,
              tenDangNhap: username,
              matKhau: '123456',
              hoTen: 'TS. Nguyễn Thế Anh (Ban Giám Đốc)',
              email: 'bod@company.com',
              gioiTinh: 'Nam',
              tuoi: 48,
              idVaiTro: 2, // Ban Giám Đốc
              idPhongBan: 1,
              idChucVu: 1,
            );
          } else if (username.toLowerCase() == 'admin') {
            return NhanVien(
              idNhanVien: 999,
              tenDangNhap: username,
              matKhau: '123456',
              hoTen: 'Quản Trị Viên Hệ Thống (Admin)',
              email: 'admin@company.com',
              gioiTinh: 'Nam',
              tuoi: 35,
              idVaiTro: 1, // Admin
              idPhongBan: 1,
              idChucVu: 1,
            );
          } else if (username.toLowerCase() == 'truongphong') {
            return NhanVien(
              idNhanVien: 18,
              tenDangNhap: username,
              matKhau: '123456',
              hoTen: 'Trần Quốc Toản (Trưởng Phòng)',
              email: 'toan.tq@company.com',
              gioiTinh: 'Nam',
              tuoi: 38,
              idVaiTro: 3, // Trưởng phòng
              idPhongBan: 1,
              idChucVu: 1,
            );
          }
          return NhanVien(
            idNhanVien: 99,
            tenDangNhap: username,
            matKhau: '123456',
            hoTen: 'Nhân Viên Thử Nghiệm ($username)',
            email: '$username@company.com',
            gioiTinh: 'Nam',
            tuoi: 28,
            idVaiTro: 4, // Nhân viên
            namTaiCongTy: 3,
            tongNamKinhNghiem: 5,
            khoangCachDiLam: 8,
          );
        },
      );

      if (password == '123456' ||
          (user.matKhau != null && user.matKhau == password)) {
        widget.onLoginSuccess(user);
      } else {
        if (!mounted) return;
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Đăng Nhập Thất Bại'),
            content: const Text('Mật khẩu không chính xác! (Mặc định: 123456)'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Đóng'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Lỗi Kết Nối Server'),
          content: Text(
            'Không kết nối được server (${_api.baseUrl}).\nĐổi IP hoặc dùng Offline?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SettingsScreen(),
                  ),
                );
              },
              child: const Text('Đổi IP Backend'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                widget.onLoginSuccess(
                  NhanVien(
                    idNhanVien: 1,
                    tenDangNhap: 'nv01',
                    hoTen: 'Hoàng Văn Thắng (Demo Offline)',
                    email: 'nv01@company.com',
                    gioiTinh: 'Nam',
                    tuoi: 31,
                    namTaiCongTy: 6,
                    tongNamKinhNghiem: 8,
                    khoangCachDiLam: 6,
                  ),
                );
              },
              child: const Text('Đăng nhập Demo'),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _loginQuick(String username) {
    _usernameController.text = username;
    _passwordController.text = '123456';
    _handleLogin();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // App Brand Logo
                  Center(
                    child: Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primary.withValues(alpha: 0.35),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/logo.png',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      AppTheme.primary,
                                      AppTheme.secondary,
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(22),
                                ),
                                child: const Center(
                                  child: Text(
                                    'HR',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 34,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Title
                  const Center(
                    child: Text(
                      'HRM KPI DSS',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Center(
                    child: Text(
                      'Đánh giá hiệu suất & Hỗ trợ ra quyết định 9-Box',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Login Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Đăng nhập',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Username
                          TextField(
                            controller: _usernameController,
                            decoration: const InputDecoration(
                              labelText: 'Tên đăng nhập',
                              hintText: 'Nhập tên đăng nhập',
                              prefixIcon: Icon(Icons.person_outline_rounded),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Password
                          TextField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              labelText: 'Mật khẩu',
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: AppTheme.textMuted,
                                ),
                                onPressed: () {
                                  setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),

                          // Login button
                          ElevatedButton(
                            onPressed: _isLoading ? null : _handleLogin,
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Đăng nhập',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                          ),

                          const SizedBox(height: 16),
                          const Divider(color: AppTheme.border),
                          const SizedBox(height: 12),

                          // Quick logins
                          const Text(
                            'Tài khoản mẫu nhanh:',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _loginQuick('nv01'),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: const Text('nv01 (Star)'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _loginQuick('nv02'),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: const Text('nv02 (High-Pot)'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _loginQuick('nv03'),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: const Text('nv03 (Core)'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _loginQuick('admin'),
                                  icon: const Icon(
                                    Icons.shield_rounded,
                                    size: 14,
                                    color: Colors.red,
                                  ),
                                  label: const Text(
                                    'Admin',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _loginQuick('truongphong'),
                                  icon: const Icon(
                                    Icons.badge_rounded,
                                    size: 14,
                                    color: Colors.indigo,
                                  ),
                                  label: const Text(
                                    'Trưởng Phòng',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => _loginQuick('bgd'),
                              icon: const Icon(
                                Icons.admin_panel_settings_rounded,
                                size: 16,
                                color: Colors.amber,
                              ),
                              label: const Text(
                                'Đăng nhập BOD',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.primaryDark,
                                side: const BorderSide(
                                  color: AppTheme.primary,
                                  width: 1.2,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Server settings shortcut
                  TextButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SettingsScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.settings_ethernet_rounded, size: 18),
                    label: Text(
                      'Cấu hình IP Backend (${_api.baseUrl})',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
