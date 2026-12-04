import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:hrm_kpi_dss_mobile/models/nhan_vien.dart';
import 'package:hrm_kpi_dss_mobile/screens/login_screen.dart';
import 'package:hrm_kpi_dss_mobile/screens/home_screen.dart';
import 'package:hrm_kpi_dss_mobile/screens/executive_screen.dart';
import 'package:hrm_kpi_dss_mobile/screens/evaluation_screen.dart';
import 'package:hrm_kpi_dss_mobile/screens/result_screen.dart';
import 'package:hrm_kpi_dss_mobile/screens/iot_attendance_screen.dart';
import 'package:hrm_kpi_dss_mobile/screens/ai_hub_screen.dart';
import 'package:hrm_kpi_dss_mobile/screens/ai_chat_screen.dart';
import 'package:hrm_kpi_dss_mobile/screens/employee_directory_screen.dart';
import 'package:hrm_kpi_dss_mobile/screens/settings_screen.dart';
import 'package:hrm_kpi_dss_mobile/theme/app_theme.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final testBodUser = NhanVien(
    idNhanVien: 888,
    tenDangNhap: 'bgd',
    matKhau: '123456',
    hoTen: 'TS. Nguyễn Thế Anh (BOD)',
    email: 'bod@company.com',
    gioiTinh: 'Nam',
    tuoi: 48,
    idVaiTro: 2,
    idPhongBan: 1,
    idChucVu: 1,
  );

  final testEmpUser = NhanVien(
    idNhanVien: 1,
    tenDangNhap: 'nv01',
    matKhau: '123456',
    hoTen: 'Hoàng Văn Thắng',
    email: 'thang.hv@company.com',
    gioiTinh: 'Nam',
    tuoi: 29,
    idVaiTro: 4,
    idPhongBan: 1,
    idChucVu: 2,
    namTaiCongTy: 3,
    tongNamKinhNghiem: 6,
    khoangCachDiLam: 7,
  );

  Widget makeTestableWidget(Widget child) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: Scaffold(body: child),
    );
  }

  testWidgets('Chụp ảnh màn hình toàn bộ luồng App Flutter HRM KPI DSS', (WidgetTester tester) async {
    await binding.convertFlutterSurfaceToImage();

    // 01. Login Screen
    await tester.pumpWidget(makeTestableWidget(LoginScreen(onLoginSuccess: (_) {})));
    await tester.pumpAndSettle(const Duration(milliseconds: 600));
    await binding.takeScreenshot('01_login_screen');

    // 02. BOD Executive Dashboard & 9-Box Matrix
    await tester.pumpWidget(makeTestableWidget(ExecutiveScreen(currentUser: testBodUser)));
    await tester.pumpAndSettle(const Duration(milliseconds: 600));
    await binding.takeScreenshot('02_bod_executive_dashboard');

    // 03. Home KPI Dashboard (Nhân viên)
    await tester.pumpWidget(makeTestableWidget(HomeScreen(user: testEmpUser, onNavigateTab: (_) {})));
    await tester.pumpAndSettle(const Duration(milliseconds: 600));
    await binding.takeScreenshot('03_home_kpi_dashboard');

    // 04. Đánh giá KPI & Khung năng lực ASK
    await tester.pumpWidget(makeTestableWidget(EvaluationScreen(user: testEmpUser, onNavigateTab: (_) {})));
    await tester.pumpAndSettle(const Duration(milliseconds: 600));
    await binding.takeScreenshot('04_evaluation_kpi_form');

    // 05. Báo cáo kết quả DSS & Đề xuất chính sách
    await tester.pumpWidget(makeTestableWidget(ResultScreen(user: testEmpUser)));
    await tester.pumpAndSettle(const Duration(milliseconds: 600));
    await binding.takeScreenshot('05_dss_result_screen');

    // 06. Trạm Chấm công IoT Wokwi ESP32
    await tester.pumpWidget(makeTestableWidget(IotAttendanceScreen(currentUser: testEmpUser)));
    await tester.pumpAndSettle(const Duration(milliseconds: 600));
    await binding.takeScreenshot('06_iot_attendance_screen');

    // 07. Trung tâm 4 Mô hình AI Hub
    await tester.pumpWidget(makeTestableWidget(AiHubScreen(currentUser: testBodUser)));
    await tester.pumpAndSettle(const Duration(milliseconds: 600));
    await binding.takeScreenshot('07_ai_hub_screen');

    // 08. Trợ lý ảo AI Chatbot 4.0 với Robot Icon
    await tester.pumpWidget(makeTestableWidget(AiChatScreen(currentUser: testBodUser, isExecutive: true)));
    await tester.pumpAndSettle(const Duration(milliseconds: 600));
    await binding.takeScreenshot('08_ai_chat_assistant_screen');

    // 09. Danh bạ 50+ Nhân sự & Tìm kiếm
    await tester.pumpWidget(makeTestableWidget(EmployeeDirectoryScreen(currentUser: testBodUser)));
    await tester.pumpAndSettle(const Duration(milliseconds: 600));
    await binding.takeScreenshot('09_employee_directory_screen');

    // 10. Cấu hình kết nối hệ thống Settings
    await tester.pumpWidget(makeTestableWidget(const SettingsScreen()));
    await tester.pumpAndSettle(const Duration(milliseconds: 600));
    await binding.takeScreenshot('10_settings_screen');
  });
}
