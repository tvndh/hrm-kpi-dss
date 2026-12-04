import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/nhan_vien.dart';
import '../services/api_service.dart';
import '../services/pdf_report_service.dart';
import '../theme/app_theme.dart';

class EmployeeDirectoryScreen extends StatefulWidget {
  final NhanVien currentUser;
  const EmployeeDirectoryScreen({super.key, required this.currentUser});

  @override
  State<EmployeeDirectoryScreen> createState() =>
      _EmployeeDirectoryScreenState();
}

class _EmployeeDirectoryScreenState extends State<EmployeeDirectoryScreen> {
  final ApiService _api = ApiService();
  List<NhanVien> _allEmployees = [];
  List<NhanVien> _filteredEmployees = [];
  bool _isLoading = true;
  String _searchQuery = '';
  int _selectedDept = 0; // 0: Tất cả, 1: CNTT, 2: Kinh Doanh, 3: Nhân Sự, 4: Kế Toán, 5: Vận Hành

  final List<String> _departments = [
    'Tất cả',
    'Khối CNTT',
    'Kinh Doanh',
    'Nhân Sự',
    'Kế Toán',
    'Vận Hành',
  ];

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  Future<void> _loadEmployees() async {
    setState(() => _isLoading = true);
    final list = await _api.getAllEmployees();
    if (mounted) {
      setState(() {
        _allEmployees = list;
        _applyFilters();
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    List<NhanVien> result = _allEmployees;

    // Filter by department
    if (_selectedDept > 0) {
      result = result.where((e) {
        if (e.idPhongBan != null) {
          return e.idPhongBan == _selectedDept;
        }
        return false;
      }).toList();
    }

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      result = result.where((e) {
        return e.hoTen.toLowerCase().contains(q) ||
            e.tenDangNhap.toLowerCase().contains(q) ||
            e.email.toLowerCase().contains(q);
      }).toList();
    }

    _filteredEmployees = result;
  }

  void _showEmployeeDetail(NhanVien emp) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppTheme.primary.withValues(alpha: 0.15),
                  child: Text(
                    emp.initials,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        emp.hoTen,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${emp.tenDangNhap} • ${emp.email}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            _infoRow('Mã nhân viên:', '#${emp.idNhanVien}'),
            _infoRow('Phòng ban:', _getDeptName(emp.idPhongBan)),
            _infoRow(
              'Tuổi & Giới tính:',
              '${emp.tuoi ?? 28} tuổi • ${emp.gioiTinh ?? "Nam"}',
            ),
            _infoRow('Thâm niên:', '${emp.thamNienHienThi} tại công ty'),
            _infoRow('Khoảng cách đi làm:', '${emp.khoangCachDiLam ?? 5} km'),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.check_rounded),
                label: const Text('Đóng'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
        ],
      ),
    );
  }

  String _getDeptName(int? id) {
    switch (id) {
      case 1:
        return 'Khối CNTT';
      case 2:
        return 'Khối Kinh Doanh';
      case 3:
        return 'Khối Nhân Sự';
      case 4:
        return 'Khối Kế Toán';
      case 5:
        return 'Khối Vận Hành';
      default:
        return 'Phòng Ban Tổng Hợp';
    }
  }

  bool get _isAdmin =>
      widget.currentUser.idVaiTro == 1 ||
      widget.currentUser.tenDangNhap.toLowerCase() == 'admin';

  Future<void> _openImportPdfSheet() async {
    if (!_isAdmin) return;
    List<Map<String, dynamic>> parsedEmployees = [];
    String statusMsg = 'Chọn file PDF hoặc xem mẫu.';
    bool isLoading = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  '📥 Nhập hồ sơ PDF',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  statusMsg,
                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: isLoading
                            ? null
                            : () async {
                                setSheetState(() => isLoading = true);
                                final bytes = await _api.downloadSampleEmployeePdf();
                                setSheetState(() => isLoading = false);
                                if (!ctx.mounted) return;
                                if (bytes != null) {
                                  await PdfReportService.previewExistingPdfBytes(
                                    ctx,
                                    bytes: bytes,
                                    fileName: 'Mau_Ho_So_Nhan_Vien_HRM.pdf',
                                  );
                                } else {
                                  setSheetState(() {
                                    statusMsg = '⚠️ Không tải được PDF mẫu.';
                                  });
                                }
                              },
                        icon: const Icon(Icons.download_rounded, size: 16),
                        label: const Text('Xem mẫu', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: isLoading
                            ? null
                            : () async {
                                final picked = await FilePicker.pickFile(
                                  dialogTitle: 'Chọn file PDF hồ sơ nhân viên',
                                  type: FileType.custom,
                                  allowedExtensions: ['pdf'],
                                );
                                if (picked == null) return;
                                setSheetState(() {
                                  isLoading = true;
                                  statusMsg = '⏳ Đang phân tích file "${picked.name}"...';
                                });
                                final bytes = await picked.readAsBytes();
                                final res = await _api.previewImportEmployeePdf(
                                  bytes: bytes,
                                  fileName: picked.name,
                                  role: 'ADMIN',
                                );
                                final rawList = res['employees'];
                                final list = (rawList is List)
                                    ? rawList
                                        .whereType<Map>()
                                        .map((e) => Map<String, dynamic>.from(e))
                                        .toList()
                                    : <Map<String, dynamic>>[];
                                setSheetState(() {
                                  isLoading = false;
                                  parsedEmployees = list;
                                  if (res['success'] == true && list.isNotEmpty) {
                                    statusMsg = '✅ Đọc được ${list.length} hồ sơ từ "${picked.name}".';
                                  } else {
                                    statusMsg = res['message']?.toString() ?? '⚠️ Không đọc được hồ sơ nào.';
                                  }
                                });
                              },
                        icon: const Icon(Icons.upload_file_rounded, size: 16),
                        label: const Text('Chọn PDF', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                  ],
                ),
                if (isLoading) ...[
                  const SizedBox(height: 14),
                  const Center(child: CircularProgressIndicator()),
                ],
                if (parsedEmployees.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: parsedEmployees.length,
                      separatorBuilder: (_, idx) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final emp = parsedEmployees[i];
                        final isUpdate = emp['importAction'] == 'UPDATE';
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            emp['hoTen']?.toString() ?? '--',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                          subtitle: Text(
                            '${emp['email']} • ${emp['tenPhongBan']} (${emp['tenChucVu']})',
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isUpdate
                                  ? Colors.orange.withValues(alpha: 0.15)
                                  : Colors.green.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              isUpdate ? 'Cập nhật' : 'Thêm mới',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: isUpdate ? Colors.orange.shade800 : Colors.green.shade800,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: isLoading
                        ? null
                        : () async {
                            setSheetState(() => isLoading = true);
                            final saveRes = await _api.confirmImportEmployeePdf(
                              employees: parsedEmployees,
                              role: 'ADMIN',
                            );
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            _loadEmployees();
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(saveRes['message']?.toString() ?? 'Đã lưu hồ sơ!'),
                                  backgroundColor:
                                      saveRes['success'] == true ? AppTheme.success : AppTheme.danger,
                                ),
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.success),
                    icon: const Icon(Icons.check_circle_rounded),
                    label: Text('Lưu ${parsedEmployees.length} hồ sơ'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('👥 Nhân sự'),
        actions: [
          if (_isAdmin)
            IconButton(
              icon: const Icon(Icons.upload_file_rounded, color: AppTheme.primary),
              tooltip: 'Nhập PDF',
              onPressed: _openImportPdfSheet,
            ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_rounded),
            tooltip: 'Xuất PDF',
            onPressed: () => PdfReportService.exportEmployeesListPdf(
              context: context,
              user: widget.currentUser,
              employees: _filteredEmployees,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Làm mới',
            onPressed: _loadEmployees,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Tìm tên, tài khoản, email',
                prefixIcon: const Icon(Icons.search_rounded),
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 0,
                  horizontal: 16,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (val) {
                setState(() {
                  _searchQuery = val.trim();
                  _applyFilters();
                });
              },
            ),
          ),

          // Department Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: List.generate(_departments.length, (idx) {
                final isSelected = _selectedDept == idx;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(_departments[idx]),
                    selected: isSelected,
                    selectedColor: AppTheme.primary.withValues(alpha: 0.2),
                    checkmarkColor: AppTheme.primary,
                    labelStyle: TextStyle(
                      color: isSelected
                          ? AppTheme.primary
                          : AppTheme.textPrimary,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.normal,
                      fontSize: 12,
                    ),
                    onSelected: (val) {
                      setState(() {
                        _selectedDept = idx;
                        _applyFilters();
                      });
                    },
                  ),
                );
              }),
            ),
          ),

          const SizedBox(height: 8),

          // Employee Count Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Hiển thị ${_filteredEmployees.length} / ${_allEmployees.length} nhân sự',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Đồng bộ CSDL',
                    style: TextStyle(
                      color: AppTheme.success,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(),

          // List View
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredEmployees.isEmpty
                ? const Center(child: Text('Không có nhân sự phù hợp.'))
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: _filteredEmployees.length,
                    separatorBuilder: (ctx, i) => const SizedBox(height: 8),
                    itemBuilder: (ctx, idx) {
                      final emp = _filteredEmployees[idx];
                      return Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppTheme.primary.withValues(
                              alpha: 0.12,
                            ),
                            child: Text(
                              emp.initials,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primary,
                              ),
                            ),
                          ),
                          title: Text(
                            emp.hoTen,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            '${emp.tenDangNhap} • ${_getDeptName(emp.idPhongBan)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: AppTheme.textMuted,
                          ),
                          onTap: () => _showEmployeeDetail(emp),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
