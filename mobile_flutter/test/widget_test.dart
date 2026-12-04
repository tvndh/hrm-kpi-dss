import 'package:flutter_test/flutter_test.dart';
import 'package:hrm_kpi_dss_mobile/main.dart';

void main() {
  testWidgets('App renders LoginScreen correctly', (WidgetTester tester) async {
    await tester.pumpWidget(const HrmMobileApp());
    expect(find.text('HRM KPI DSS'), findsWidgets);
    expect(find.text('ĐĂNG NHẬP HỆ THỐNG'), findsOneWidget);
  });
}
