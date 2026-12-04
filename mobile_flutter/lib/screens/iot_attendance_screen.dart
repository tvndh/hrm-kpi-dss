import 'package:material_ui/material_ui.dart';

import '../models/nhan_vien.dart';
import '../services/api_service.dart';
import '../services/pdf_report_service.dart';
import '../theme/app_theme.dart';

class IotAttendanceScreen extends StatefulWidget {
  final NhanVien currentUser;
  const IotAttendanceScreen({super.key, required this.currentUser});

  @override
  State<IotAttendanceScreen> createState() => _IotAttendanceScreenState();
}

class _IotAttendanceScreenState extends State<IotAttendanceScreen> {
  final ApiService _api = ApiService();
  final TextEditingController _pinController = TextEditingController(
    text: '1001',
  );
  bool _isPunching = false;
  String _lcdLine1 = 'WOKWI ESP32 STATION';
  String _lcdLine2 = 'SẴN SÀNG CHẤM CÔNG';
  Color _lcdLedColor = Colors.grey;
  List<Map<String, dynamic>> _logs = [];

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _loadLogs() async {
    final list = await _api.getIotLogs();
    if (mounted) {
      setState(() => _logs = list);
    }
  }

  Future<void> _doPunchIn(String pin) async {
    if (pin.isEmpty) return;
    setState(() {
      _isPunching = true;
      _lcdLine1 = 'ĐANG XÁC THỰC...';
      _lcdLine2 = 'MÃ PIN: $pin';
      _lcdLedColor = Colors.amber;
    });

    final res = await _api.submitIotAttendance(pin);

    if (mounted) {
      final hoTen = res['hoTen'] ?? 'Nhân viên #$pin';
      final status = res['trangThai'] ?? 'ON_TIME';
      final isOntime = status == 'ON_TIME';

      setState(() {
        _isPunching = false;
        _lcdLine1 = isOntime ? 'XIN CHÀO: $hoTen' : 'ĐI MUỘN: $hoTen';
        _lcdLine2 = isOntime ? 'CHẤM CÔNG HỢP LỆ!' : 'ĐÃ GHI NHẬN ĐI MUỘN';
        _lcdLedColor = isOntime ? Colors.greenAccent : Colors.redAccent;
      });

      _loadLogs();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '⏱️ $hoTen: ${res['thongBao'] ?? "Chấm công thành công!"}',
          ),
          backgroundColor: isOntime ? AppTheme.success : AppTheme.warning,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _pressKey(String char) {
    if (char == 'C') {
      _pinController.clear();
    } else if (char == '#') {
      _doPunchIn(_pinController.text.trim());
    } else {
      if (_pinController.text.length < 8) {
        _pinController.text += char;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('⏱️ Trạm IoT Wokwi'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_rounded),
            tooltip: 'Xuất PDF',
            onPressed: () => PdfReportService.exportIotLogsPdf(
              context: context,
              user: widget.currentUser,
              logs: _logs,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Làm mới',
            onPressed: _loadLogs,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // LCD 16x2 Simulator Widget
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.blueAccent.withValues(alpha: 0.5),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blueAccent.withValues(alpha: 0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.developer_board,
                            color: Colors.blueAccent,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'WOKWI ESP32 • LCD 16x2 I2C',
                            style: TextStyle(
                              color: Colors.blueAccent,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: _lcdLedColor,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: _lcdLedColor,
                              blurRadius: 6,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // LCD Screen Area (Green/Blue Matrix style)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF022C22),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF059669)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _lcdLine1,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            color: Color(0xFF34D399),
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _lcdLine2,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            color: Color(0xFF34D399),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Nhiệt độ DHT22: 26.5°C',
                        style: TextStyle(color: Colors.white60, fontSize: 11),
                      ),
                      Text(
                        'Khóa KPI: Bật 🔒',
                        style: TextStyle(
                          color: Colors.amber,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Quick Punch In Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Chấm công nhanh',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _pinController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Mã nhân viên / PIN',
                              hintText: 'Nhập mã (VD: 1001)',
                              prefixIcon: const Icon(Icons.pin_rounded),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: _isPunching
                              ? null
                              : () => _doPunchIn(_pinController.text.trim()),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primary,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                          ),
                          icon: const Icon(
                            Icons.fingerprint_rounded,
                            color: Colors.white,
                          ),
                          label: const Text(
                            'Quẹt Thẻ',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Virtual Keypad 4x4 (ESP32 Wokwi)
                    const Text(
                      'Bàn phím phần cứng ảo (Keypad 4x4):',
                      style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                    ),
                    const SizedBox(height: 6),
                    Column(
                      children:
                          [
                            ['1', '2', '3', 'A'],
                            ['4', '5', '6', 'B'],
                            ['7', '8', '9', 'C'],
                            ['*', '0', '#', 'D'],
                          ].map((row) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                children: row.map((k) {
                                  return Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                      ),
                                      child: OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 8,
                                          ),
                                          backgroundColor: k == '#'
                                              ? AppTheme.primary.withValues(
                                                  alpha: 0.1,
                                                )
                                              : (k == 'C'
                                                    ? Colors.red.withValues(
                                                        alpha: 0.1,
                                                      )
                                                    : Colors.white),
                                        ),
                                        onPressed: () => _pressKey(k),
                                        child: Text(
                                          k,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: k == '#'
                                                ? AppTheme.primary
                                                : (k == 'C'
                                                      ? Colors.red
                                                      : AppTheme.textPrimary),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            );
                          }).toList(),
                    ),
                    const SizedBox(height: 12),
                    // Quick Buttons for demo
                    Wrap(
                      spacing: 8,
                      children: [
                        ActionChip(
                          avatar: const Icon(Icons.person, size: 14),
                          label: const Text(
                            '#1001 (Thắng - Đúng giờ)',
                            style: TextStyle(fontSize: 11),
                          ),
                          onPressed: () {
                            _pinController.text = '1001';
                            _doPunchIn('1001');
                          },
                        ),
                        ActionChip(
                          avatar: const Icon(Icons.person, size: 14),
                          label: const Text(
                            '#1002 (Tuấn - Muộn)',
                            style: TextStyle(fontSize: 11),
                          ),
                          onPressed: () {
                            _pinController.text = '1002';
                            _doPunchIn('1002');
                          },
                        ),
                        ActionChip(
                          avatar: const Icon(Icons.person, size: 14),
                          label: const Text(
                            '#1003 (Hà)',
                            style: TextStyle(fontSize: 11),
                          ),
                          onPressed: () {
                            _pinController.text = '1003';
                            _doPunchIn('1003');
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Real-time Attendance Logs Card
            Card(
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
                            Icon(
                              Icons.history_rounded,
                              color: AppTheme.primary,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Nhật ký chấm công',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${_logs.length} bản ghi',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(),
                    if (_logs.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Text('Chưa có dữ liệu hôm nay.'),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _logs.length,
                        separatorBuilder: (ctx, i) => const Divider(height: 1),
                        itemBuilder: (ctx, i) {
                          final log = _logs[i];
                          final isOntime =
                              (log['trangThai'] ?? '').toString() == 'ON_TIME';
                          final statusColor = isOntime
                              ? AppTheme.success
                              : AppTheme.warning;

                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 16,
                              backgroundColor: statusColor.withValues(
                                alpha: 0.15,
                              ),
                              child: Icon(
                                isOntime
                                    ? Icons.check_circle_outline
                                    : Icons.access_time_rounded,
                                color: statusColor,
                                size: 18,
                              ),
                            ),
                            title: Text(
                              log['hoTen']?.toString() ??
                                  'Nhân viên #${log['maNhanVien']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text(
                              '${log['thoiGian']} • ${log['phongBan'] ?? "CNTT"} • ${log['ghiChu'] ?? ""}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                isOntime ? 'Đúng giờ' : 'Đi muộn',
                                style: TextStyle(
                                  color: statusColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
