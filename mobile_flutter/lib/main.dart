import 'package:material_ui/material_ui.dart';

import 'models/nhan_vien.dart';
import 'screens/login_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HrmMobileApp());
}

class HrmMobileApp extends StatefulWidget {
  const HrmMobileApp({super.key});

  @override
  State<HrmMobileApp> createState() => _HrmMobileAppState();
}

class _HrmMobileAppState extends State<HrmMobileApp> {
  NhanVien? _currentUser;

  void _handleLoginSuccess(NhanVien user) {
    setState(() {
      _currentUser = user;
    });
  }

  void _handleLogout() {
    setState(() {
      _currentUser = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HRM KPI DSS Mobile',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: _currentUser == null
          ? LoginScreen(onLoginSuccess: _handleLoginSuccess)
          : MainNavigationScreen(user: _currentUser!, onLogout: _handleLogout),
    );
  }
}
