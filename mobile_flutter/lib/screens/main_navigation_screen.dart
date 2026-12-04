import 'package:material_ui/material_ui.dart';

import '../models/nhan_vien.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'evaluation_screen.dart';
import 'result_screen.dart';
import 'settings_screen.dart';
import 'executive_screen.dart';
import 'employee_directory_screen.dart';
import 'iot_attendance_screen.dart';
import 'ai_hub_screen.dart';
import 'ai_chat_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  final NhanVien user;
  final VoidCallback onLogout;

  const MainNavigationScreen({
    super.key,
    required this.user,
    required this.onLogout,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  late bool _isExecutiveMode;

  @override
  void initState() {
    super.initState();
    // Nếu user có idVaiTro == 1 hoặc username là 'bgd'/'admin', mở mặc định chế độ Ban Giám Đốc
    _isExecutiveMode =
        widget.user.idVaiTro == 1 ||
        widget.user.tenDangNhap.toLowerCase() == 'bgd' ||
        widget.user.tenDangNhap.toLowerCase() == 'admin';
  }

  void _navigateToTab(int index) {
    setState(() => _currentIndex = index);
  }

  void _toggleRoleMode() {
    setState(() {
      _isExecutiveMode = !_isExecutiveMode;
      _currentIndex = 0;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isExecutiveMode
              ? 'Đã chuyển sang Ban Giám Đốc'
              : 'Đã chuyển sang Nhân Viên',
        ),
        backgroundColor: _isExecutiveMode
            ? AppTheme.primaryDark
            : AppTheme.primary,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đăng xuất'),
        content: const Text(
          'Bạn muốn đăng xuất khỏi hệ thống?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              widget.onLogout();
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            child: const Text('Đăng Xuất'),
          ),
        ],
      ),
    );
  }

  String get _appBarTitle {
    if (_isExecutiveMode) {
      switch (_currentIndex) {
        case 0:
          return 'BOD • Điều Hành Nhân Tài';
        case 1:
          return 'BOD • Hồ Sơ Cá Nhân';
        case 2:
          return 'BOD • Báo Cáo DSS';
        case 3:
          return 'Cài đặt';
        default:
          return 'BOD Dashboard';
      }
    } else {
      switch (_currentIndex) {
        case 0:
          return 'HRM KPI DSS';
        case 1:
          return 'Tự đánh giá';
        case 2:
          return 'Báo cáo DSS';
        case 3:
          return 'Cài đặt';
        default:
          return 'HRM KPI DSS';
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Danh sách màn hình theo vai trò
    final employeeScreens = [
      HomeScreen(user: widget.user, onNavigateTab: _navigateToTab),
      EvaluationScreen(user: widget.user, onNavigateTab: _navigateToTab),
      ResultScreen(user: widget.user),
      SettingsScreen(
        user: widget.user,
        isExecutive: false,
        showAppBar: false,
        onLogout: widget.onLogout,
      ),
    ];

    final executiveScreens = [
      ExecutiveScreen(currentUser: widget.user),
      HomeScreen(user: widget.user, onNavigateTab: _navigateToTab),
      ResultScreen(user: widget.user),
      SettingsScreen(
        user: widget.user,
        isExecutive: true,
        showAppBar: false,
        onLogout: widget.onLogout,
      ),
    ];

    final currentScreens = _isExecutiveMode
        ? executiveScreens
        : employeeScreens;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/logo.png',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: _isExecutiveMode
                        ? Colors.amber.shade800
                        : AppTheme.primary,
                    child: Center(
                      child: Text(
                        _isExecutiveMode ? 'BOD' : 'HR',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _appBarTitle,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Trạm IoT Chấm Công',
            icon: const Icon(
              Icons.fingerprint_rounded,
              color: AppTheme.secondary,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      IotAttendanceScreen(currentUser: widget.user),
                ),
              );
            },
          ),
          if (_isExecutiveMode)
            IconButton(
              tooltip: 'Trung Tâm 4 Mô Hình AI (BOD)',
              icon: const Icon(Icons.smart_toy_rounded, color: Colors.purple),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AiHubScreen(currentUser: widget.user),
                  ),
                );
              },
            ),
          IconButton(
            tooltip: _isExecutiveMode
                ? 'Trợ Lý AI Điều Hành BOD (4 Mô Hình AI)'
                : 'Trợ Lý AI Học Tập & Kỹ Năng',
            icon: const Icon(Icons.chat_bubble_rounded, color: Colors.purple),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AiChatScreen(
                    currentUser: widget.user,
                    isExecutive: _isExecutiveMode,
                  ),
                ),
              );
            },
          ),
          // Nút chuyển đổi vai trò nhanh (Chỉ hiển thị cho tài khoản Lãnh Đạo / Admin để demo)
          if (widget.user.idVaiTro == 1 ||
              widget.user.idVaiTro == 2 ||
              widget.user.tenDangNhap.toLowerCase() == 'admin' ||
              widget.user.tenDangNhap.toLowerCase() == 'bgd')
            IconButton(
              tooltip: _isExecutiveMode
                  ? 'Đang ở Chế độ Ban Giám Đốc (Bấm để xem thử góc nhìn Nhân viên)'
                  : 'Đang ở góc nhìn Nhân Viên (Bấm để quay về Ban Giám Đốc)',
              icon: Icon(
                _isExecutiveMode
                    ? Icons.admin_panel_settings
                    : Icons.switch_account_outlined,
                color: _isExecutiveMode
                    ? Colors.amber.shade700
                    : AppTheme.primary,
              ),
              onPressed: _toggleRoleMode,
            ),
          IconButton(
            tooltip: 'Đăng xuất',
            icon: const Icon(
              Icons.logout_rounded,
              color: AppTheme.textSecondary,
            ),
            onPressed: _confirmLogout,
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _isExecutiveMode
                      ? [const Color(0xFF0F172A), Colors.amber.shade800]
                      : [AppTheme.primary, AppTheme.secondary],
                ),
              ),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.white,
                child: Text(
                  widget.user.initials,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: _isExecutiveMode
                        ? Colors.amber.shade800
                        : AppTheme.primary,
                  ),
                ),
              ),
              otherAccountsPictures: [
                CircleAvatar(
                  backgroundColor: Colors.white,
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/logo.png',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.school_rounded,
                        color: AppTheme.primary,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ],
              accountName: Text(
                widget.user.hoTen,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              accountEmail: Text(
                '${widget.user.tenDangNhap} • ${_isExecutiveMode ? "Ban Giám Đốc" : (widget.user.idVaiTro == 3 ? "Trưởng Phòng" : "Nhân Viên")}',
                style: const TextStyle(fontSize: 13, color: Colors.white70),
              ),
            ),
            // Trạm IoT Chấm Công Ảo
            ListTile(
              leading: const Icon(
                Icons.fingerprint_rounded,
                color: AppTheme.secondary,
              ),
              title: const Text('⏱️ Trạm IoT Wokwi'),
              subtitle: const Text(
                'ESP32 Wokwi • Khóa điểm KPI',
                style: TextStyle(fontSize: 11),
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        IotAttendanceScreen(currentUser: widget.user),
                  ),
                );
              },
            ),
            // Nếu là Ban Giám Đốc: hiển thị thêm công cụ điều hành và danh sách nhân sự
            if (_isExecutiveMode) ...[
              ListTile(
                leading: const Icon(
                  Icons.groups_rounded,
                  color: AppTheme.primary,
                ),
                title: const Text('👥 Nhân sự'),
                subtitle: const Text(
                  'Quản lý hồ sơ nhân viên',
                  style: TextStyle(fontSize: 11),
                ),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          EmployeeDirectoryScreen(currentUser: widget.user),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.smart_toy_rounded,
                  color: Colors.purple,
                ),
                title: const Text('🤖 Trung tâm AI'),
                subtitle: const Text(
                  'Turnover, KNN, Isolation, NLP',
                  style: TextStyle(fontSize: 11),
                ),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          AiHubScreen(currentUser: widget.user),
                    ),
                  );
                },
              ),
            ],
            // Trợ lý AI
            ListTile(
              leading: const Icon(
                Icons.chat_bubble_rounded,
                color: Colors.purple,
              ),
              title: Text(
                _isExecutiveMode
                    ? '💬 Trợ Lý AI Điều Hành BOD'
                    : '💬 Trợ Lý AI Học Tập & KPI',
              ),
              subtitle: Text(
                _isExecutiveMode
                    ? 'Điều hành nhân sự, rủi ro nghỉ việc & thiên vị'
                    : 'Tư vấn lộ trình kỹ năng & quy chế chấm công',
                style: const TextStyle(fontSize: 11),
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AiChatScreen(
                      currentUser: widget.user,
                      isExecutive: _isExecutiveMode,
                    ),
                  ),
                );
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout_rounded, color: AppTheme.danger),
              title: const Text('Đăng Xuất'),
              onTap: () {
                Navigator.pop(context);
                _confirmLogout();
              },
            ),
          ],
        ),
      ),
      body: currentScreens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _navigateToTab,
        backgroundColor: Colors.white,
        elevation: 3,
        indicatorColor: _isExecutiveMode
            ? Colors.amber.withValues(alpha: 0.2)
            : AppTheme.primary.withValues(alpha: 0.15),
        destinations: _isExecutiveMode
            ? const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(
                    Icons.dashboard_rounded,
                    color: AppTheme.primaryDark,
                  ),
                  label: 'Điều Hành BOD',
                ),
                NavigationDestination(
                  icon: Icon(Icons.badge_outlined),
                  selectedIcon: Icon(
                    Icons.badge_rounded,
                    color: AppTheme.primaryDark,
                  ),
                  label: 'Cá Nhân',
                ),
                NavigationDestination(
                  icon: Icon(Icons.analytics_outlined),
                  selectedIcon: Icon(
                    Icons.analytics_rounded,
                    color: AppTheme.primaryDark,
                  ),
                  label: 'Báo Cáo DSS',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(
                    Icons.settings_rounded,
                    color: AppTheme.primaryDark,
                  ),
                  label: 'Cài Đặt',
                ),
              ]
            : const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(
                    Icons.home_rounded,
                    color: AppTheme.primary,
                  ),
                  label: 'Trang chủ',
                ),
                NavigationDestination(
                  icon: Icon(Icons.rate_review_outlined),
                  selectedIcon: Icon(
                    Icons.rate_review_rounded,
                    color: AppTheme.primary,
                  ),
                  label: 'Tự Đánh Giá',
                ),
                NavigationDestination(
                  icon: Icon(Icons.analytics_outlined),
                  selectedIcon: Icon(
                    Icons.analytics_rounded,
                    color: AppTheme.primary,
                  ),
                  label: 'Báo Cáo DSS',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(
                    Icons.settings_rounded,
                    color: AppTheme.primary,
                  ),
                  label: 'Cài Đặt',
                ),
              ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'ai_chat_fab',
        backgroundColor: Colors.purple.shade700,
        tooltip: _isExecutiveMode
            ? 'Hỏi Trợ Lý AI Điều Hành BOD (4 Mô Hình AI)'
            : 'Hỏi Trợ Lý AI Học Tập & Kỹ Năng',
        child: const Text('🤖', style: TextStyle(fontSize: 24)),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AiChatScreen(
                currentUser: widget.user,
                isExecutive: _isExecutiveMode,
              ),
            ),
          );
        },
      ),
    );
  }
}
