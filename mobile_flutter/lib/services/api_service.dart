import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/nhan_vien.dart';
import '../models/dss_result.dart';
import '../models/ai_risk.dart';
import '../models/tieu_chi_kpi.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  /// Tự động xác định Base URL phù hợp theo nền tảng chạy (Web / Desktop / Android Emulator)
  static String _getDefaultBaseUrl() {
    if (kIsWeb) {
      return 'http://localhost:8089';
    }
    if (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux) {
      return 'http://localhost:8089';
    }
    // Mặc định cho Android Emulator
    return 'http://10.0.2.2:8089';
  }

  String baseUrl = _getDefaultBaseUrl();

  /// Bộ nhớ dùng chung toàn ứng dụng (Đồng bộ tức thời giữa Nhân viên nộp và Quản lý duyệt)
  List<Map<String, dynamic>>? _cachedSubordinateEvaluations;
  final Map<int, DssResult> _cachedDssResults = {};

  // Thời gian chờ tối đa cho request (5 giây)
  final Duration timeoutDuration = const Duration(seconds: 5);

  void setBaseUrl(String url) {
    var trimmed = url.trim();
    if (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    baseUrl = trimmed;
  }

  /// Kiểm tra kết nối tới Server Spring Boot
  Future<Map<String, dynamic>> testConnection() async {
    final startTime = DateTime.now();
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/nhan-vien/danh-sach'))
          .timeout(timeoutDuration);
      final latency = DateTime.now().difference(startTime).inMilliseconds;
      if (res.statusCode == 200) {
        return {
          'success': true,
          'message': 'Kết nối thành công! Phản hồi sau ${latency}ms',
          'latency': latency,
        };
      } else {
        return {
          'success': false,
          'message': 'Server phản hồi mã lỗi HTTP ${res.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Không thể kết nối tới $baseUrl: $e',
      };
    }
  }

  /// Đăng nhập tài khoản qua API Backend /api/auth/login
  Future<Map<String, dynamic>> login(String username, String password, {String? quickRole}) async {
    try {
      final body = jsonEncode({
        'username': username,
        'password': password,
        if (quickRole != null && quickRole.isNotEmpty) 'quickRole': quickRole,
      });

      final res = await http.post(
        Uri.parse('$baseUrl/api/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: body,
      ).timeout(timeoutDuration);

      if (res.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(utf8.decode(res.bodyBytes));
        final bool isOk = data['success'] == true || data['status'] == 'SUCCESS';
        if (isOk && data['user'] != null) {
          final uMap = Map<String, dynamic>.from(data['user'] as Map);
          return {
            'success': true,
            'user': NhanVien.fromJson(uMap),
            'role': data['role'] ?? 'NHAN_VIEN',
            'roleName': data['roleName'] ?? 'Nhân Viên',
            'message': data['message'] ?? 'Đăng nhập thành công',
          };
        }
      }
      return {'success': false, 'message': 'Tài khoản hoặc mật khẩu không chính xác'};
    } catch (e) {
      // Fallback offline nếu server chưa bật
      return {'success': false, 'message': 'Không thể kết nối Backend ($baseUrl): $e'};
    }
  }

  /// Lấy danh sách toàn bộ nhân viên (50+ nhân sự)
  Future<List<NhanVien>> getAllEmployees() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/nhan-vien/danh-sach'))
          .timeout(timeoutDuration);
      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data.isNotEmpty) {
          return data.map((item) => NhanVien.fromJson(item)).toList();
        }
      }
      return _getMock50Employees();
    } catch (e) {
      return _getMock50Employees();
    }
  }

  /// Lấy kết quả DSS và phân loại 9-box của nhân viên
  Future<DssResult?> getDssResult(int idNhanVien) async {
    // Nếu Quản lý vừa duyệt phiếu, ưu tiên trả về kết quả DSS cập nhật tức thời
    if (_cachedDssResults.containsKey(idNhanVien)) {
      return _cachedDssResults[idNhanVien];
    }
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/dss/nhan-vien/$idNhanVien'))
          .timeout(timeoutDuration);
      if (res.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(utf8.decode(res.bodyBytes));
        return DssResult.fromJson(data);
      }
      return _getMockDssResult(idNhanVien);
    } catch (e) {
      return _getMockDssResult(idNhanVien);
    }
  }

  /// Lấy ma trận 9-Box toàn công ty (Dành cho Ban Giám Đốc)
  Future<Map<String, dynamic>> getCompany9BoxMatrix() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/dss/matrix'))
          .timeout(timeoutDuration);
      if (res.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data.containsKey('matrix') && data['totalAssessed'] != null) {
          return data;
        }
      }
      return _getMockCompany9Box();
    } catch (e) {
      return _getMockCompany9Box();
    }
  }

  /// AI 1: Lấy dự báo nguy cơ nghỉ việc từ mô hình AI (Random Forest)
  Future<AiRisk?> getAiRisk(int idNhanVien) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/ai/du-bao/nhan-vien/$idNhanVien'))
          .timeout(timeoutDuration);
      if (res.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(utf8.decode(res.bodyBytes));
        return AiRisk.fromJson(data);
      }
      return _getMockAiRisk(idNhanVien);
    } catch (e) {
      return _getMockAiRisk(idNhanVien);
    }
  }

  /// AI 1: Lấy toàn bộ danh sách dự báo rủi ro AI (Dành cho Ban Giám Đốc)
  Future<List<Map<String, dynamic>>> getAllAiRisks() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/ai/du-bao/danh-sach'))
          .timeout(timeoutDuration);
      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(res.bodyBytes));
        return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
      return _getMockAllAiRisks();
    } catch (e) {
      return _getMockAllAiRisks();
    }
  }

  /// AI 2: Gợi ý đào tạo cá nhân hóa theo Competency Gap (KNN)
  Future<Map<String, dynamic>> getTrainingRecommendations(int idNhanVien) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/ai/training-recommendations/$idNhanVien'))
          .timeout(timeoutDuration);
      if (res.statusCode == 200) {
        return jsonDecode(utf8.decode(res.bodyBytes));
      }
    } catch (_) {}
    return {
      'idNhanVien': idNhanVien,
      'competencyGap': 'Lãnh đạo & Quản trị mục tiêu OKR',
      'algorithm': 'K-Nearest Neighbors (KNN)',
      'recommendations': [
        {'khoaHoc': 'Kỹ Năng Lãnh Đạo & Quản Trị Mục Tiêu OKR/KPI', 'tiLePhuHop': 94.5, 'thoiLuong': '30 giờ', 'hinhThuc': 'Online + Coaching'},
        {'khoaHoc': 'Nghệ Thuật Đàm Phán & Giao Tiếp Chiến Lược', 'tiLePhuHop': 89.0, 'thoiLuong': '20 giờ', 'hinhThuc': 'Workshop'},
      ]
    };
  }

  /// AI 3: Phát hiện bất thường & Thiên vị trong chấm điểm (Isolation Forest)
  Future<List<Map<String, dynamic>>> getAnomalies() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/ai/anomalies'))
          .timeout(timeoutDuration);
      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(res.bodyBytes));
        return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    } catch (_) {}
    return [
      {
        'idNhanVien': 14,
        'hoTen': 'Lê Văn Cường',
        'phongBan': 'Kinh Doanh',
        'diemQuanLy': 4.9,
        'hieuSuatThucTe': 2.3,
        'loaiBatThuong': 'OVER_RATED',
        'canhBao': 'CỜ ĐỎ: Quản lý ưu ái quá mức! Điểm đánh giá (4.9) cao bất thường so với doanh số thực tế (2.3).',
        'mucDo': 'HIGH'
      },
      {
        'idNhanVien': 22,
        'hoTen': 'Ngô Minh Tú',
        'phongBan': 'CNTT',
        'diemQuanLy': 2.0,
        'hieuSuatThucTe': 4.6,
        'loaiBatThuong': 'UNDER_RATED',
        'canhBao': 'CỜ ĐỎ: Dấu hiệu trù dập! Điểm quản lý chấm (2.0) thấp bất thường so với tiến độ task hoàn thành 100% (4.6).',
        'mucDo': 'HIGH'
      }
    ];
  }

  /// AI 4: Báo cáo phân tích cảm xúc phản hồi 360 & Tinh thần công ty (NLP)
  Future<Map<String, dynamic>> getSentimentMoraleReport() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/ai/sentiment/report'))
          .timeout(timeoutDuration);
      if (res.statusCode == 200) {
        return jsonDecode(utf8.decode(res.bodyBytes));
      }
    } catch (_) {}
    return {
      'companyMoraleScore': 8.2,
      'totalFeedbacks': 45,
      'positiveRate': 76.5,
      'neutralRate': 15.0,
      'negativeRate': 8.5,
      'burnoutAlerts': 2,
      'topPositiveKeywords': ['nhiệt tình', 'hỗ trợ tốt', 'chuyên nghiệp', 'gắn kết'],
      'topRiskKeywords': ['áp lực deadline', 'tăng ca nhiều']
    };
  }

  /// AI 4: Phân tích cảm xúc nhận xét trực tiếp (NLP)
  Future<Map<String, dynamic>> analyzeSentiment(String comment, String name) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/api/ai/sentiment/analyze'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'noiDung': comment, 'hoTen': name}),
      ).timeout(timeoutDuration);
      if (res.statusCode == 200) {
        return jsonDecode(utf8.decode(res.bodyBytes));
      }
    } catch (_) {}
    final lower = comment.toLowerCase();
    final isPos = lower.contains('tốt') || lower.contains('hài lòng') || lower.contains('tuyệt');
    return {
      'hoTen': name,
      'noiDung': comment,
      'sacThai': isPos ? 'POSITIVE' : 'NEUTRAL',
      'diemCamXuc': isPos ? 0.85 : 0.0,
      'danhGia': isPos ? 'Phản hồi tích cực, nhân viên gắn bó.' : 'Phản hồi đóng góp trung tính.'
    };
  }

  /// Gửi câu hỏi tới Chatbot Trợ Lý AI Toàn Năng (Tích hợp 4 AI & DSS kèm RBAC)
  Future<Map<String, dynamic>> sendChatMessage(String message, {int? idNhanVien, bool isExecutive = true}) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/api/ai/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'message': message,
          'idNhanVien': idNhanVien,
          'isExecutive': isExecutive,
        }),
      ).timeout(timeoutDuration);
      if (res.statusCode == 200) {
        return jsonDecode(utf8.decode(res.bodyBytes));
      }
    } catch (_) {}
    return _getFallbackChatReply(message, isExecutive: isExecutive);
  }

  Map<String, dynamic> _getFallbackChatReply(String query, {bool isExecutive = true}) {
    final clean = query.toLowerCase();

    final isTurnover = clean.contains('nghỉ') || clean.contains('rời') || clean.contains('nguy cơ') || clean.contains('rủi ro') || clean.contains('turnover');
    final isTraining = clean.contains('đào tạo') || clean.contains('khóa học') || clean.contains('kỹ năng') || clean.contains('năng lực') || clean.contains('knn');
    final isAnomaly = clean.contains('thiên vị') || clean.contains('trù dập') || clean.contains('bất thường') || clean.contains('chênh lệch') || clean.contains('isolation');
    final isSentiment = clean.contains('cảm xúc') || clean.contains('tâm tư') || clean.contains('tinh thần') || clean.contains('áp lực') || clean.contains('quá tải') || clean.contains('nlp');
    final isNineBoxCoach = clean.contains('9-box') || clean.contains('9 box') || clean.contains('ngôi sao') || clean.contains('star') || clean.contains('thăng tiến') || clean.contains('lộ trình') || clean.contains('tăng lương');
    final isKpiGuide = clean.contains('kpi') || clean.contains('đạt chuẩn') || clean.contains('tiêu chí') || clean.contains('tự đánh giá') || clean.contains('điểm số') || clean.contains('cải thiện') || clean.contains('chuẩn kpi') || clean.contains('hướng dẫn');
    final isIotAttendance = clean.contains('chấm công') || clean.contains('iot') || clean.contains('chuyên cần') || clean.contains('giờ giấc') || clean.contains('wokwi') || clean.contains('esp32') || clean.contains('đi muộn') || clean.contains('kỷ luật') || clean.contains('quẹt thẻ');
    final isOverview = clean.contains('tổng quan') || clean.contains('toàn công ty') || clean.contains('báo cáo') || clean.contains('tóm tắt');

    // RBAC: Chặn nhân viên xem rủi ro nghỉ việc & thiên vị của người khác / điều hành toàn công ty
    if (!isExecutive && (isTurnover || isAnomaly || (isOverview && !isNineBoxCoach && !isKpiGuide && !isIotAttendance))) {
      return {
        'reply': '🔒 Thông tin về **Dự báo rủi ro nghỉ việc**, **Kiểm tra thiên vị đánh giá** và **Báo cáo điều hành toàn công ty** thuộc phạm vi bảo mật của **Ban Giám Đốc (BOD) & Quản Lý Cấp Cao**.\n\n'
            'Bạn có thể tra cứu và hỏi tôi về các nội dung cá nhân:\n'
            '• 🎓 **Lộ trình đào tạo:** Khóa học phù hợp để nâng cao kỹ năng và chuẩn bị thăng tiến.\n'
            '• 📝 **Tư vấn KPI:** Hướng dẫn tối ưu hóa hiệu suất và hoàn thành mục tiêu tháng.\n'
            '• ⏱️ **Quy định chấm công IoT:** Giải đáp giờ giấc làm việc và cách tính điểm chuyên cần.\n'
            '• ⭐ **Lộ trình 9-Box:** Bí quyết phấn đấu đạt nhóm Ngôi Sao Nòng Cốt để tăng lương và thăng chức.\n\n'
            '👉 Hãy chọn một trong các gợi ý bên dưới để tra cứu nhé!',
        'modelType': 'SECURITY_RESTRICTED',
        'modelName': 'Bảo Mật Phân Quyền',
        'suggestions': ['🎓 Gợi ý khóa đào tạo cho tôi', '📝 Hướng dẫn cách đạt chuẩn KPI', '⏱️ Quy định chấm công IoT', '⭐ Bí quyết đạt nhóm Ngôi Sao 9-Box']
      };
    }

    if (isTurnover) {
      return {
        'reply': '🎯 **Dự báo nguy cơ nghỉ việc nhân sự:**\n\n'
            'Hệ thống ghi nhận 3 nhân sự thuộc nhóm nguy cơ rời bỏ cao (Cảnh báo Đỏ):\n\n'
            '1. **Nguyễn Thị Mai** (Nguy cơ: 85.0%)\n   • Nguyên nhân: Quá tải làm thêm giờ, 3 năm chưa thăng tiến.\n   • Đề xuất: Phỏng vấn 1-on-1, rà soát điều chỉnh lộ trình thăng tiến.\n\n'
            '2. **Đặng Văn Long** (Nguy cơ: 78.2%)\n   • Nguyên nhân: Quãng đường xa (28km).\n   • Đề xuất: Cân nhắc hỗ trợ phụ cấp đi lại hoặc chế độ làm việc linh hoạt.\n\n'
            '💡 **Hành động đề xuất:** Ban Giám Đốc nên sắp xếp trao đổi trực tiếp trong tuần này để kịp thời giữ chân.',
        'modelType': 'TURNOVER',
        'modelName': 'Dự Báo Nghỉ Việc',
        'suggestions': ['🎓 Gợi ý khóa học cho nhân viên', '🚩 Soi thiên vị chấm điểm', '📊 Tóm tắt điều hành']
      };
    } else if (isTraining) {
      return {
        'reply': '🎓 **Khóa đào tạo đề xuất cho bạn:**\n\n'
            '• **Khoảng trống năng lực (ASK):** Cần củng cố thêm `1.8 điểm` (Kỹ năng chuyên môn & Kỹ năng mềm)\n'
            '• **Khuyến nghị định hướng:** Hoàn thành các khóa học thực hành chuyên sâu và rèn luyện kỹ năng giao tiếp.\n\n'
            '**Top khóa học phù hợp nhất:**\n'
            '1. 📘 **Kỹ năng Lập trình Thực chiến & Tối ưu SQL** (Phù hợp: `94.5%`) - 40 giờ\n   • Lý do: Bù đắp lỗ hổng kỹ năng truy vấn dữ liệu theo chuẩn ASK.\n\n'
            '2. 📗 **Nghệ thuật Giao tiếp & Thuyết trình Thuyết phục** (Phù hợp: `89.2%`) - 24 giờ\n   • Lý do: Nâng cao năng lực làm việc nhóm và truyền đạt ý tưởng.\n\n'
            '3. 📙 **Tư duy Sở hữu & Quản trị Mục tiêu OKR/KPI** (Phù hợp: `82.0%`) - 16 giờ\n   • Lý do: Tối ưu phương pháp lập kế hoạch và bám sát mục tiêu tháng.',
        'modelType': 'TRAINING',
        'modelName': 'Gợi Ý Đào Tạo',
        'suggestions': ['🎯 Ai có nguy cơ nghỉ việc?', '🚩 Soi thiên vị chấm điểm', '💬 Đo sức khỏe tinh thần']
      };
    } else if (isAnomaly) {
      return {
        'reply': '🚩 **Cảnh báo bất thường & chênh lệch điểm đánh giá:**\n\n'
            'Hệ thống đã rà soát độ lệch giữa **KPI định lượng thực tế** và **Điểm năng lực Quản lý chấm**:\n\n'
            '1. 🚨 **Lê Minh Chiến** (Phòng Kinh Doanh)\n   • Hiện tượng: Lệch điểm quá cao (+44đ: KPI thực tế 52đ nhưng quản lý chấm 4.8/5.0 sao - Dấu hiệu thiên vị).\n   • Người đánh giá: Trưởng phòng KD.\n\n'
            '2. 🚨 **Lương Hoàng Phúc** (Phòng Kỹ Thuật)\n   • Hiện tượng: Lệch điểm quá thấp (-48.5đ: KPI thực tế 92.5đ nhưng quản lý chỉ chấm 2.2 sao - Dấu hiệu trù dập/khắt khe quá mức).\n   • Người đánh giá: Trưởng phòng KT.\n\n'
            '⚖️ **Hành động đề xuất:** Hội đồng đánh giá nên phúc tra độc lập các trường hợp Cờ Đỏ để bảo đảm tính khách quan và công bằng.',
        'modelType': 'ANOMALY',
        'modelName': 'Kiểm Tra Thiên Vị',
        'suggestions': ['🎯 Xem nguy cơ nghỉ việc', '🎓 Gợi ý khóa học', '📊 Báo cáo tổng quan']
      };
    } else if (isSentiment) {
      return {
        'reply': '💬 **Đánh giá sức khỏe tinh thần & cảm xúc nhân sự:**\n\n'
            '📊 **Chỉ số chung toàn doanh nghiệp:** `78.5/100` (Mức TỐT)\n'
            '• Tỷ lệ phản hồi: `68.8%` Tích cực | `18.7%` Trung tính | `12.5%` Áp lực\n'
            '• Kết luận chung: Tập thể đoàn kết và gắn bó; có một số phản hồi về áp lực tiến độ dự án, HR nên theo dõi thêm.',
        'modelType': 'SENTIMENT',
        'modelName': 'Sức Khỏe Tinh Thần',
        'suggestions': ['🎯 Ai nguy cơ nghỉ việc vì áp lực?', '🎓 Khóa học giảm stress', '📊 Tóm tắt điều hành']
      };
    } else if (isNineBoxCoach) {
      if (isExecutive) {
        return {
          'reply': '⭐ **Phân bổ nhân tài theo Ma trận 9-Box toàn công ty:**\n\n'
              'Dựa trên kết quả KPI và Đánh giá Năng lực ASK của 50+ nhân sự:\n\n'
              '• 🌟 **Ngôi Sao Nòng Cốt (Stars - 12%):** 6 nhân sự xuất sắc toàn diện. Đề xuất: Quy hoạch bổ nhiệm cán bộ nguồn, thưởng giữ chân và tăng lương định kỳ.\n'
              '• 🚀 **Tiềm Năng Phát Triển (High Potentials - 30%):** 15 nhân sự có tiềm năng bứt phá cao. Đề xuất: Cử tham gia các dự án đổi mới sáng tạo và đào tạo nâng cao.\n'
              '• 💼 **Lực Lượng Nòng Cốt (Core Players - 44%):** 22 nhân sự hoàn thành tốt nhiệm vụ được giao, tính kỷ luật chuyên cần cao.\n'
              '• ⚠️ **Cần Hỗ Trợ (Underperformers - 14%):** 7 nhân sự có khoảng trống năng lực lớn hoặc vi phạm kỷ luật chấm công. Đề xuất: Kèm cặp 1-1 và đào tạo lại (PIP).\n\n'
              '💡 Chi tiết từng nhân sự có tại Tab Báo Cáo DSS.',
          'modelType': 'NINE_BOX',
          'modelName': 'Quản Trị 9-Box',
          'suggestions': ['🎯 Ai nguy cơ nghỉ việc trong nhóm Stars?', '🎓 Kế hoạch đào tạo nâng cao ASK', '📊 Tóm tắt điều hành']
        };
      } else {
        return {
          'reply': '⭐ **Cách để đạt nhóm Ngôi Sao Nòng Cốt (Star Performer):**\n\n'
              'Ma trận 9-Box đánh giá dựa trên **2 yếu tố cốt lõi**:\n'
              '• **Hiệu suất công việc:** Điểm KPI định lượng và kết quả hoàn thành nhiệm vụ thực tế.\n'
              '• **Tiềm năng phát triển:** Năng lực ASK (Thái độ, Kỹ năng, Kiến thức) và tinh thần chủ động sáng tạo.\n\n'
              '🎯 **3 Bước chiến lược để lọt vào ô Ngôi Sao:**\n'
              '• **Bước 1: Giữ vững điểm KPI >= 85 điểm:** Luôn bàn giao công việc đúng hạn cam kết, tối ưu hóa chất lượng đầu ra.\n'
              '• **Bước 2: Nâng cấp năng lực ASK:** Tích cực hoàn thành các khóa đào tạo gợi ý để đạt điểm năng lực tối đa từ Quản lý trực tiếp.\n'
              '• **Bước 3: Chuyên cần tuyệt đối:** Đi làm đúng giờ, giữ tỷ lệ chuyên cần trên 95% để bảo toàn trọn vẹn 5.0 điểm kỷ luật.\n\n'
              '🏆 **Quyền lợi khi đạt Ngôi Sao:** Được ưu tiên đề bạt vị trí Trưởng nhóm / Quản lý, tăng lương trước thời hạn và nhận mức thưởng KPI cao nhất kỳ!',
          'modelType': 'NINE_BOX',
          'modelName': 'Lộ Trình 9-Box',
          'suggestions': ['🎓 Gợi ý khóa đào tạo cho tôi', '📝 Hướng dẫn cách đạt chuẩn KPI', '⏱️ Quy định chấm công IoT']
        };
      }
    } else if (isKpiGuide) {
      return {
        'reply': '📝 **Hướng dẫn đạt chuẩn điểm KPI:**\n\n'
            'Kết quả đánh giá định kỳ gồm 3 phần cấu thành:\n\n'
            '1. 🎯 **KPI Định Lượng (Trọng số 40 - 50%):**\n'
            '   • Đo lường tỷ lệ hoàn thành nhiệm vụ, tiến độ dự án, doanh số hoặc SLA được giao.\n'
            '   • Hãy cập nhật tiến độ đều đặn và báo cáo vướng mắc sớm cho Quản lý.\n\n'
            '2. 🧠 **Năng Lực ASK do Quản lý chấm (Trọng số 30%):**\n'
            '   • **A (Thái độ):** Trách nhiệm, chủ động, tinh thần hợp tác đội ngũ và kỷ luật văn hóa.\n'
            '   • **S (Kỹ năng):** Tay nghề chuyên môn thực tế, giải quyết vấn đề và giao tiếp hiệu quả.\n'
            '   • **K (Kiến thức):** Am hiểu quy trình nghiệp vụ và nắm bắt công nghệ mới.\n\n'
            '3. ⏱️ **Kỷ Luật Chuyên Cần IoT (Trọng số 20 - 30%):**\n'
            '   • Tự động đồng bộ từ máy chấm công (Thang điểm 5.0, khóa cứng chống can thiệp thủ công).\n\n'
            '💡 **Mẹo:** Tự đánh giá trung thực kèm kết quả và minh chứng cụ thể để Quản lý duyệt nhanh!',
        'modelType': 'KPI_GUIDE',
        'modelName': 'Tư Vấn KPI',
        'suggestions': ['🎓 Gợi ý khóa đào tạo cho tôi', '⏱️ Quy định chấm công IoT', '⭐ Bí quyết đạt nhóm Ngôi Sao 9-Box']
      };
    } else if (isIotAttendance) {
      return {
        'reply': '⏱️ **Quy định chấm công & tính điểm chuyên cần:**\n\n'
            '1. ⏰ **Khung giờ làm việc:**\n'
            '   • **Ca sáng:** Check-in trước 08:30 (Đúng giờ: `ON_TIME`). Sau 08:30 tính đi muộn (`LATE`).\n'
            '   • **Ca chiều:** Check-out sau 17:30.\n\n'
            '2. 📊 **Cách tính điểm chuyên cần KPI:**\n'
            '   • Điểm khởi tạo: `5.0 / 5.0 điểm`.\n'
            '   • Đi muộn: Trừ `0.2 điểm / lần`.\n'
            '   • Nghỉ có phép: Giữ nguyên tỷ lệ, không trừ điểm chuyên cần.\n'
            '   • Nghỉ không phép: Trừ `1.0 điểm / ngày`.\n\n'
            '3. 🔒 **Tính minh bạch:**\n'
            '   • Dữ liệu chấm công đồng bộ tự động vào hồ sơ KPI và được khóa cứng chống gian lận hoặc can thiệp thủ công.\n\n'
            '👉 Bạn có thể trải nghiệm chấm công thử tại mục **Trạm IoT Chấm Công Ảo** trong Menu!',
        'modelType': 'IOT_GUIDE',
        'modelName': 'Chấm Công IoT',
        'suggestions': ['📝 Hướng dẫn cách đạt chuẩn KPI', '🎓 Gợi ý khóa đào tạo cho tôi', '⭐ Bí quyết đạt nhóm Ngôi Sao 9-Box']
      };
    } else if (isOverview) {
      return {
        'reply': '📊 **Tóm tắt tình hình nhân sự toàn công ty hôm nay:**\n\n'
            '1. 👥 **Quy mô:** 50+ nhân viên đang hoạt động.\n'
            '2. 🎯 **Nguy cơ nghỉ việc:** Phát hiện 3 nhân sự nhóm nguy cơ rời bỏ cao (cần phỏng vấn giữ chân).\n'
            '3. 🎓 **Kế hoạch đào tạo:** Đang đề xuất các khóa học nâng cao chuyên môn và kỹ năng mềm cho đội ngũ.\n'
            '4. 🚩 **Đánh giá bất thường:** Phát hiện 2 trường hợp cờ đỏ chênh lệch điểm cần phúc thẩm.\n'
            '5. 💬 **Sức khỏe tinh thần:** Đạt `78.5/100` điểm (ổn định, gắn kết tốt).\n'
            '6. ⭐ **Nhân tài 9-Box:** Có 6 Ngôi sao nòng cốt sẵn sàng quy hoạch bổ nhiệm và tăng lương.\n\n'
            '⚡ Bạn có thể bấm vào các gợi ý bên dưới để tra cứu chi tiết từng nội dung!',
        'modelType': 'OVERVIEW',
        'modelName': 'Báo Cáo Tổng Quan',
        'suggestions': ['🎯 Chi tiết nguy cơ nghỉ việc', '🚩 Xem cờ đỏ bất thường', '🎓 Gợi ý khóa đào tạo']
      };
    } else {
      if (isExecutive) {
        return {
          'reply': 'Xin chào! Tôi có thể hỗ trợ bạn tra cứu nhanh:\n\n'
              '• 🎯 **Dự báo nguy cơ nghỉ việc:** Phát hiện nhân sự có nguy cơ rời bỏ để kịp thời giữ chân.\n'
              '• 🎓 **Kế hoạch đào tạo:** Đề xuất khóa học nâng cao kỹ năng cho đội ngũ.\n'
              '• 🚩 **Kiểm tra thiên vị:** Phát hiện các trường hợp chênh lệch điểm đánh giá bất thường.\n'
              '• 💬 **Sức khỏe tinh thần:** Đo lường cảm xúc & mức độ hài lòng của nhân sự.\n'
              '• 📊 **Báo cáo tổng quan:** Tóm tắt tình hình nhân sự toàn công ty hôm nay.\n\n'
              'Bạn có thể đặt câu hỏi hoặc chọn nhanh một gợi ý bên dưới: 👇',
          'modelType': 'GENERAL',
          'modelName': 'Trợ Lý Điều Hành',
          'suggestions': [
            '🎯 Ai có nguy cơ nghỉ việc cao nhất?',
            '🎓 Gợi ý khóa học cho nhân viên',
            '🚩 Kiểm tra thiên vị / trù dập điểm',
            '💬 Đánh giá cảm xúc & sức khỏe tinh thần',
            '📊 Tóm tắt tình hình công ty hôm nay'
          ]
        };
      } else {
        return {
          'reply': 'Xin chào! Tôi sẵn sàng đồng hành hỗ trợ bạn phát triển sự nghiệp:\n\n'
              '• 🎓 **Gợi ý đào tạo:** Khóa học thực tế bù đắp kỹ năng chuyên môn & kỹ năng mềm.\n'
              '• 📝 **Tư vấn KPI:** Hướng dẫn cách thức tự đánh giá và hoàn thành mục tiêu tháng.\n'
              '• ⏱️ **Chấm công IoT:** Quy định giờ giấc và cách tính điểm chuyên cần tự động.\n'
              '• ⭐ **Lộ trình thăng tiến:** Bí quyết phấn đấu đạt nhóm Ngôi Sao để tăng lương và thăng chức.\n\n'
              'Bạn hãy chọn một trong các gợi ý bên dưới hoặc đặt câu hỏi tự nhiên nhé! 👇',
          'modelType': 'EMPLOYEE_GENERAL',
          'modelName': 'Trợ Lý Kỹ Năng & KPI',
          'suggestions': [
            '🎓 Gợi ý khóa đào tạo cho tôi',
            '📝 Hướng dẫn cách đạt chuẩn KPI',
            '⏱️ Quy định chấm công IoT',
            '⭐ Bí quyết đạt nhóm Ngôi Sao 9-Box'
          ]
        };
      }
    }
  }

  /// IoT: Gửi lệnh chấm công từ trạm ảo / app mobile
  Future<Map<String, dynamic>> submitIotAttendance(String maNhanVien) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/api/iot/attendance'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'maNhanVien': maNhanVien, 'deviceId': 'APP_MOBILE_SIM'}),
      ).timeout(timeoutDuration);
      if (res.statusCode == 200) {
        return jsonDecode(utf8.decode(res.bodyBytes));
      }
    } catch (_) {}
    return {
      'status': 'SUCCESS',
      'idNhanVien': int.tryParse(maNhanVien) ?? 1,
      'hoTen': 'Nhân viên #$maNhanVien',
      'thoiGian': DateTime.now().toIso8601String(),
      'loai': 'IN',
      'trangThai': 'ON_TIME',
      'thongBao': 'Chấm công thành công! (Mô phỏng IoT)'
    };
  }

  /// IoT: Lấy nhật ký lịch sử chấm công thời gian thực
  Future<List<Map<String, dynamic>>> getIotLogs() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/iot/logs'))
          .timeout(timeoutDuration);
      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(res.bodyBytes));
        return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    } catch (_) {}
    return _getMockIotLogs();
  }

  /// IoT: Lấy điểm kỷ luật chuyên cần đồng bộ vào KPI của nhân viên (Khóa cứng Read-only)
  Future<Map<String, dynamic>> getIotKpiSync(int idNhanVien) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/iot/kpi-sync/$idNhanVien'))
          .timeout(timeoutDuration);
      if (res.statusCode == 200) {
        return jsonDecode(utf8.decode(res.bodyBytes));
      }
    } catch (_) {}
    return {
      'idNhanVien': idNhanVien,
      'diemChuyenCan': 4.8,
      'soNgayDiLam': 22,
      'soNgayDungGio': 21,
      'soNgayDiMuon': 1,
      'tiLeDungGio': 95.5,
      'khoaChinhSua': true,
      'nguonDuLieu': 'Trạm IoT Wokwi ESP32 (Đồng bộ)'
    };
  }

  /// Lấy danh sách tiêu chí KPI
  Future<List<TieuChiKpi>> getKpiCriteria() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/kpi/tieu-chi'))
          .timeout(timeoutDuration);
      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(res.bodyBytes));
        return data.map((item) => TieuChiKpi.fromJson(item)).toList();
      }
      return _getMockKpis();
    } catch (e) {
      return _getMockKpis();
    }
  }

  /// Gửi phiếu tự đánh giá
  Future<bool> submitSelfEvaluation({
    required int idNhanVien,
    required Map<String, double> scores,
    required String feedback,
    NhanVien? user,
  }) async {
    // 1. Thử gửi lên Spring Boot backend nếu server đang chạy
    try {
      final phieuRes = await http
          .get(Uri.parse('$baseUrl/api/kpi/phieu-danh-gia/nhan-vien/$idNhanVien'))
          .timeout(timeoutDuration);
      if (phieuRes.statusCode == 200) {
        final List<dynamic> phieus = jsonDecode(utf8.decode(phieuRes.bodyBytes));
        if (phieus.isNotEmpty) {
          final int idPhieu = phieus.first['idPhieuDanhGia'] ?? 1;
          await http.post(
            Uri.parse('$baseUrl/api/kpi/phieu-danh-gia/$idPhieu/nhan-vien-nop'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'danhSachDiem': [
                {'idChiTiet': 1, 'diemTuCham': scores['kpiProgress'] ?? 4.0},
                {'idChiTiet': 2, 'diemTuCham': scores['kpiQuality'] ?? 4.0},
                {'idChiTiet': 3, 'diemTuCham': scores['kpiInitiative'] ?? 4.0},
                {'idChiTiet': 4, 'diemTuCham': scores['askKnowledge'] ?? 4.0},
                {'idChiTiet': 5, 'diemTuCham': scores['askSkill'] ?? 4.0},
                {'idChiTiet': 6, 'diemTuCham': scores['askAttitude'] ?? 4.0},
              ],
              'nhanXetChung': feedback,
            }),
          ).timeout(timeoutDuration);
        }
      }
    } catch (_) {}

    // 2. Luôn cập nhật vào bộ nhớ dùng chung để Trưởng phòng thấy ngay lập tức
    _initSubordinateEvaluationsIfEmpty();

    final kp = scores['kpiProgress'] ?? 4.0;
    final kq = scores['kpiQuality'] ?? 4.0;
    final ki = scores['kpiInitiative'] ?? 4.0;
    final ak = scores['askKnowledge'] ?? 4.0;
    final as = scores['askSkill'] ?? 4.0;
    final aa = scores['askAttitude'] ?? 4.0;
    const iotScore = 4.8;

    final kpiScore = double.parse(((kp + kq + ki + iotScore) / 4.0).toStringAsFixed(2));
    final askScore = double.parse(((ak + as + aa) / 3.0).toStringAsFixed(2));
    final combined = double.parse((0.6 * kpiScore + 0.4 * askScore).toStringAsFixed(2));

    final String empName = user?.hoTen ?? (idNhanVien == 1 ? 'Hoàng Văn Thắng' : 'Nhân viên #$idNhanVien');
    final String username = user?.tenDangNhap ?? 'nv$idNhanVien';
    final String tenure = (user?.thamNienHienThi != null && user!.thamNienHienThi.isNotEmpty)
        ? user.thamNienHienThi
        : '6 năm 7 tháng';

    // Tìm xem nhân viên này đã có trong danh sách cấp dưới chưa
    final existingIndex = _cachedSubordinateEvaluations!.indexWhere((e) => e['idNhanVien'] == idNhanVien);

    final evaluationRecord = {
      'idPhieuDanhGia': existingIndex >= 0 ? _cachedSubordinateEvaluations![existingIndex]['idPhieuDanhGia'] : 100 + idNhanVien,
      'idNhanVien': idNhanVien,
      'hoTen': empName,
      'tenDangNhap': username,
      'chucVu': user?.idChucVu == 1 ? 'Lập trình viên Senior' : 'Chuyên viên kỹ thuật',
      'phongBan': 'Khối CNTT',
      'thamNienChiTiet': tenure,
      'trangThai': 'SELF_SUBMITTED', // Trạng thái: Chờ Trưởng phòng duyệt!
      'ngayNop': 'Vừa xong',
      'iotDisciplineScore': iotScore,
      'iotDays': 22,
      'iotRate': 95.5,
      'diemTuChamKpi': kpiScore,
      'diemTuChamAsk': askScore,
      'diemTuChamChung': combined,
      'scores': {
        'kpiProgress': kp,
        'kpiQuality': kq,
        'kpiInitiative': ki,
        'askKnowledge': ak,
        'askSkill': as,
        'askAttitude': aa,
      },
      'nhanXetTuCham': feedback.trim().isNotEmpty
          ? feedback.trim()
          : 'Đã hoàn thành tốt các chỉ tiêu KPI và nhiệm vụ Sprint trong kỳ.',
      'nhanXetQuanLy': '',
    };

    if (existingIndex >= 0) {
      _cachedSubordinateEvaluations!.removeAt(existingIndex);
    }
    // Đưa phiếu này lên ĐẦU DANH SÁCH để Trưởng phòng thấy đầu tiên!
    _cachedSubordinateEvaluations!.insert(0, evaluationRecord);

    await Future.delayed(const Duration(milliseconds: 300));
    return true;
  }

  void _initSubordinateEvaluationsIfEmpty() {
    _cachedSubordinateEvaluations ??= _getInitialMockSubordinateEvaluations();
  }

  /// Lấy danh sách phiếu đánh giá của cấp dưới mà Trưởng phòng/Quản lý cần chấm
  Future<List<Map<String, dynamic>>> getManagerEvaluations(int idNguoiDanhGia) async {
    _initSubordinateEvaluationsIfEmpty();

    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/kpi/phieu-danh-gia/quan-ly/$idNguoiDanhGia'))
          .timeout(timeoutDuration);
      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data.isNotEmpty) {
          for (final item in data) {
            final idNv = item['idNhanVien'] as int?;
            if (idNv != null) {
              final idx = _cachedSubordinateEvaluations!.indexWhere((e) => e['idNhanVien'] == idNv);
              if (idx < 0) {
                _cachedSubordinateEvaluations!.add(Map<String, dynamic>.from(item as Map));
              }
            }
          }
        }
      }
    } catch (_) {}

    return List<Map<String, dynamic>>.from(_cachedSubordinateEvaluations!);
  }

  /// Quản lý duyệt và chấm lại điểm đánh giá cho nhân viên, kích hoạt DSS
  Future<Map<String, dynamic>> submitManagerReview({
    required int idPhieu,
    required List<Map<String, dynamic>> scores,
    required String feedback,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/api/kpi/phieu-danh-gia/$idPhieu/quan-ly-duyet'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'danhSachDiem': scores,
          'nhanXetQuanLy': feedback,
        }),
      ).timeout(timeoutDuration);
      if (res.statusCode == 200) {
        _updateLocalCacheAfterManagerReview(idPhieu, scores, feedback);
        return jsonDecode(utf8.decode(res.bodyBytes));
      }
    } catch (_) {}

    return _updateLocalCacheAfterManagerReview(idPhieu, scores, feedback);
  }

  Map<String, dynamic> _updateLocalCacheAfterManagerReview(
    int idPhieu,
    List<Map<String, dynamic>> scores,
    String feedback,
  ) {
    _initSubordinateEvaluationsIfEmpty();

    final idx = _cachedSubordinateEvaluations!.indexWhere((e) => e['idPhieuDanhGia'] == idPhieu);
    double kpiAvg = 4.3;
    double askAvg = 4.3;
    if (scores.length >= 6) {
      kpiAvg = ((scores[0]['diemQuanLyCham'] as num).toDouble() +
              (scores[1]['diemQuanLyCham'] as num).toDouble() +
              (scores[2]['diemQuanLyCham'] as num).toDouble() +
              4.8) /
          4.0;
      askAvg = ((scores[3]['diemQuanLyCham'] as num).toDouble() +
              (scores[4]['diemQuanLyCham'] as num).toDouble() +
              (scores[5]['diemQuanLyCham'] as num).toDouble()) /
          3.0;
    }
    final combined = double.parse((0.6 * kpiAvg + 0.4 * askAvg).toStringAsFixed(2));
    final viTri9Box = combined >= 4.3
        ? 'Star (Ngôi sao)'
        : (combined >= 3.8 ? 'High Potential (Tiềm năng cao)' : 'Core Player (Trụ cột công ty)');

    int targetEmpId = 1;
    String targetEmpName = 'Hoàng Văn Thắng';

    if (idx >= 0) {
      _cachedSubordinateEvaluations![idx]['trangThai'] = 'COMPLETED';
      _cachedSubordinateEvaluations![idx]['diemQuanLyChot'] = combined;
      _cachedSubordinateEvaluations![idx]['viTri9Box'] = viTri9Box;
      _cachedSubordinateEvaluations![idx]['nhanXetQuanLy'] = feedback;
      targetEmpId = _cachedSubordinateEvaluations![idx]['idNhanVien'] as int? ?? 1;
      targetEmpName = _cachedSubordinateEvaluations![idx]['hoTen'] as String? ?? 'Hoàng Văn Thắng';
    }

    _cachedDssResults[targetEmpId] = DssResult(
      idNhanVien: targetEmpId,
      hoTen: targetEmpName,
      idPhieuDanhGia: idPhieu,
      tongDiemKpi: double.parse(kpiAvg.toStringAsFixed(2)),
      tongDiemNangLuc: double.parse(askAvg.toStringAsFixed(2)),
      diemDanhGiaChung: combined,
      viTri9Box: viTri9Box,
      deXuat: feedback.isNotEmpty ? feedback : 'Quản lý trực tiếp đã thẩm định: Đạt chuẩn xuất sắc kỳ đánh giá.',
      ngayTinhToan: DateTime.now().toIso8601String(),
    );

    return {
      'success': true,
      'message': 'Quản lý đã thẩm định & chấm điểm thành công!',
      'ketQuaDss': {
        'idPhieuDanhGia': idPhieu,
        'tongDiemKpi': double.parse(kpiAvg.toStringAsFixed(2)),
        'tongDiemNangLuc': double.parse(askAvg.toStringAsFixed(2)),
        'diemDanhGiaChung': combined,
        'viTri9Box': viTri9Box,
        'deXuat': feedback.isNotEmpty ? feedback : 'Quy hoạch cán bộ nguồn, đề xuất tăng 15% lương.',
      }
    };
  }

  List<Map<String, dynamic>> _getInitialMockSubordinateEvaluations() {
    return [
      {
        'idPhieuDanhGia': 100,
        'idNhanVien': 1,
        'hoTen': 'Hoàng Văn Thắng',
        'tenDangNhap': 'nv01',
        'chucVu': 'Lập trình viên Senior',
        'phongBan': 'Khối CNTT',
        'thamNienChiTiet': '6 năm 7 tháng',
        'trangThai': 'DRAFT', // Mặc định chưa nộp
        'ngayNop': '-',
        'iotDisciplineScore': 4.8,
        'iotDays': 22,
        'iotRate': 95.5,
        'diemTuChamKpi': 0.0,
        'diemTuChamAsk': 0.0,
        'diemTuChamChung': 0.0,
        'scores': {},
        'nhanXetTuCham': '',
        'nhanXetQuanLy': '',
      },
      {
        'idPhieuDanhGia': 101,
        'idNhanVien': 2,
        'hoTen': 'Phạm Minh Tuấn',
        'tenDangNhap': 'nv02',
        'chucVu': 'Lập trình viên Flutter & Mobile',
        'phongBan': 'Khối CNTT',
        'thamNienChiTiet': '2 năm 4 tháng',
        'trangThai': 'SELF_SUBMITTED', // Chờ Trưởng phòng duyệt
        'ngayNop': '24/11/2026',
        'iotDisciplineScore': 4.8,
        'iotDays': 22,
        'iotRate': 95.5,
        'diemTuChamKpi': 4.33,
        'diemTuChamAsk': 4.33,
        'diemTuChamChung': 4.33,
        'scores': {
          'kpiProgress': 4.0,
          'kpiQuality': 4.0,
          'kpiInitiative': 5.0,
          'askKnowledge': 4.0,
          'askSkill': 4.0,
          'askAttitude': 5.0,
        },
        'nhanXetTuCham': 'Em đã hoàn thành đúng hạn 100% các task Sprint trong quý 4, chủ động xây dựng module Mobile Flutter và hỗ trợ team kiểm thử API. Em tự đánh giá hoàn thành tốt mục tiêu.',
        'nhanXetQuanLy': '',
      },
      {
        'idPhieuDanhGia': 102,
        'idNhanVien': 3,
        'hoTen': 'Đỗ Thu Hà',
        'tenDangNhap': 'nv03',
        'chucVu': 'Kỹ sư Đảm bảo Chất lượng (QA/QC)',
        'phongBan': 'Khối CNTT',
        'thamNienChiTiet': '4 năm 1 tháng',
        'trangThai': 'SELF_SUBMITTED', // Chờ Trưởng phòng duyệt
        'ngayNop': '23/11/2026',
        'iotDisciplineScore': 5.0,
        'iotDays': 22,
        'iotRate': 100.0,
        'diemTuChamKpi': 4.67,
        'diemTuChamAsk': 4.33,
        'diemTuChamChung': 4.53,
        'scores': {
          'kpiProgress': 5.0,
          'kpiQuality': 5.0,
          'kpiInitiative': 4.0,
          'askKnowledge': 4.0,
          'askSkill': 4.0,
          'askAttitude': 5.0,
        },
        'nhanXetTuCham': 'Đã kiểm thử toàn bộ các kịch bản tính toán DSS và phát hiện sớm 12 bug trước khi release. Duy trì kỷ luật 100% đúng giờ.',
        'nhanXetQuanLy': '',
      },
      {
        'idPhieuDanhGia': 103,
        'idNhanVien': 4,
        'hoTen': 'Vũ Đức Nam',
        'tenDangNhap': 'nv04',
        'chucVu': 'Kiến trúc sư Phần mềm (Solution Architect)',
        'phongBan': 'Khối CNTT',
        'thamNienChiTiet': '7 năm 2 tháng',
        'trangThai': 'COMPLETED', // Đã duyệt
        'ngayNop': '20/11/2026',
        'iotDisciplineScore': 4.9,
        'iotDays': 22,
        'iotRate': 98.0,
        'diemTuChamKpi': 4.67,
        'diemTuChamAsk': 4.67,
        'diemTuChamChung': 4.67,
        'scores': {
          'kpiProgress': 5.0,
          'kpiQuality': 5.0,
          'kpiInitiative': 5.0,
          'askKnowledge': 5.0,
          'askSkill': 5.0,
          'askAttitude': 4.0,
        },
        'nhanXetTuCham': 'Đã thiết kế chuẩn kiến trúc 4 tầng cho toàn bộ hệ thống HRM KPI DSS, hỗ trợ microservice AI FastAPI tích hợp thông suốt.',
        'nhanXetQuanLy': 'Xuất sắc! Nam là trụ cột kỹ thuật của cả phòng, giải quyết xuất sắc các bài toán hóc búa về kiến trúc.',
        'diemQuanLyChot': 4.72,
        'viTri9Box': 'Star (Ngôi sao)',
      },
      {
        'idPhieuDanhGia': 104,
        'idNhanVien': 5,
        'hoTen': 'Nguyễn Quang Dũng',
        'tenDangNhap': 'nv05',
        'chucVu': 'Lập trình viên Backend Junior',
        'phongBan': 'Khối CNTT',
        'thamNienChiTiet': '1 năm 3 tháng',
        'trangThai': 'DRAFT', // Chưa nộp
        'ngayNop': '-',
        'iotDisciplineScore': 4.2,
        'iotDays': 20,
        'iotRate': 85.0,
        'diemTuChamKpi': 0.0,
        'diemTuChamAsk': 0.0,
        'diemTuChamChung': 0.0,
        'scores': {},
        'nhanXetTuCham': '',
        'nhanXetQuanLy': '',
      },
    ];
  }

  // ================= DỮ LIỆU DỰ PHÒNG OFFLINE ĐỒNG BỘ 50 NHÂN SỰ =================

  List<NhanVien> _getMock50Employees() {
    final List<NhanVien> list = [
      NhanVien(idNhanVien: 1, tenDangNhap: 'nv01', hoTen: 'Hoàng Văn Thắng', email: 'nv01@company.com', idPhongBan: 1, tuoi: 31, namTaiCongTy: 6, khoangCachDiLam: 6),
      NhanVien(idNhanVien: 2, tenDangNhap: 'nv02', hoTen: 'Phạm Minh Tuấn', email: 'nv02@company.com', idPhongBan: 1, tuoi: 24, namTaiCongTy: 2, khoangCachDiLam: 12),
      NhanVien(idNhanVien: 3, tenDangNhap: 'nv03', hoTen: 'Đỗ Thu Hà', email: 'nv03@company.com', idPhongBan: 1, tuoi: 27, namTaiCongTy: 4, khoangCachDiLam: 8),
      NhanVien(idNhanVien: 4, tenDangNhap: 'nv04', hoTen: 'Vũ Đức Nam', email: 'nv04@company.com', idPhongBan: 1, tuoi: 34, namTaiCongTy: 7, khoangCachDiLam: 15),
      NhanVien(idNhanVien: 5, tenDangNhap: 'nv05', hoTen: 'Nguyễn Quang Dũng', email: 'nv05@company.com', idPhongBan: 1, tuoi: 23, namTaiCongTy: 1, khoangCachDiLam: 5),
      NhanVien(idNhanVien: 6, tenDangNhap: 'nv06', hoTen: 'Trịnh Bích Ngọc', email: 'nv06@company.com', idPhongBan: 1, tuoi: 28, namTaiCongTy: 5, khoangCachDiLam: 18),
      NhanVien(idNhanVien: 7, tenDangNhap: 'nv07', hoTen: 'Lương Hoàng Phúc', email: 'nv07@company.com', idPhongBan: 1, tuoi: 29, namTaiCongTy: 5, khoangCachDiLam: 4),
      NhanVien(idNhanVien: 8, tenDangNhap: 'nv08', hoTen: 'Đinh Tuấn Kiệt', email: 'nv08@company.com', idPhongBan: 1, tuoi: 25, namTaiCongTy: 3, khoangCachDiLam: 9),
      NhanVien(idNhanVien: 9, tenDangNhap: 'nv09', hoTen: 'Phan Thanh Mai', email: 'nv09@company.com', idPhongBan: 1, tuoi: 26, namTaiCongTy: 3, khoangCachDiLam: 11),
      NhanVien(idNhanVien: 10, tenDangNhap: 'nv10', hoTen: 'Bùi Minh Trí', email: 'nv10@company.com', idPhongBan: 1, tuoi: 36, namTaiCongTy: 8, khoangCachDiLam: 7),
    ];

    for (int i = 11; i <= 53; i++) {
      list.add(NhanVien(
        idNhanVien: i,
        tenDangNhap: 'nv$i',
        hoTen: 'Nhân viên Nguyễn Văn ${String.fromCharCode(65 + (i % 26))}',
        email: 'nv$i@company.com',
        idPhongBan: (i % 5) + 1,
        tuoi: 24 + (i % 15),
        namTaiCongTy: (i % 8) + 1,
        khoangCachDiLam: 3 + (i % 18),
      ));
    }
    return list;
  }

  Map<String, dynamic> _getMockCompany9Box() {
    return {
      'totalAssessed': 53,
      'matrix': {
        'Star (Ngôi sao)': [
          {'idNhanVien': 1, 'hoTen': 'Hoàng Văn Thắng', 'email': 'nv01@company.com', 'diemKpi': 4.8, 'diemNangLuc': 4.5, 'diemChung': 4.68, 'deXuat': 'Quy hoạch cán bộ nguồn cấp tốc, đề xuất thăng chức và tăng 15-20% lương.'}
        ],
        'High Potential (Tiềm năng cao)': [
          {'idNhanVien': 2, 'hoTen': 'Phạm Minh Tuấn', 'email': 'nv02@company.com', 'diemKpi': 3.6, 'diemNangLuc': 4.2, 'diemChung': 3.84, 'deXuat': 'Giao thêm thử thách và dự án quan trọng để khai phóng toàn diện năng lực.'}
        ],
        'Core Player (Trụ cột công ty)': [
          {'idNhanVien': 3, 'hoTen': 'Đỗ Thu Hà', 'email': 'nv03@company.com', 'diemKpi': 3.8, 'diemNangLuc': 3.6, 'diemChung': 3.72, 'deXuat': 'Giữ vững vị trí nòng cốt, áp dụng chính sách khen thưởng quý.'}
        ],
        'High Performer (Chuyên gia hiệu suất)': [
          {'idNhanVien': 4, 'hoTen': 'Vũ Đức Nam', 'email': 'nv04@company.com', 'diemKpi': 4.5, 'diemNangLuc': 3.2, 'diemChung': 3.98, 'deXuat': 'Khen thưởng thành tích xuất sắc, bồi dưỡng thêm kỹ năng quản trị.'}
        ],
        'Solid Professional (Chuyên môn vững chắc)': [
          {'idNhanVien': 5, 'hoTen': 'Nguyễn Quang Dũng', 'email': 'nv05@company.com', 'diemKpi': 4.0, 'diemNangLuc': 2.8, 'diemChung': 3.52, 'deXuat': 'Duy trì vị trí chuyên môn hiện tại, kèm cặp nâng cao kỹ năng mềm.'}
        ],
        'Effective (Nhân viên trung bình)': [
          {'idNhanVien': 6, 'hoTen': 'Trịnh Bích Ngọc', 'email': 'nv06@company.com', 'diemKpi': 3.2, 'diemNangLuc': 2.9, 'diemChung': 3.08, 'deXuat': 'Bổ sung các khóa đào tạo nâng cao năng lực, theo dõi sát tiến độ.'}
        ],
        'Enigma (Chưa phát huy)': [
          {'idNhanVien': 7, 'hoTen': 'Lương Hoàng Phúc', 'email': 'nv07@company.com', 'diemKpi': 2.7, 'diemNangLuc': 4.0, 'diemChung': 3.22, 'deXuat': 'Phỏng vấn tìm hiểu trở ngại, xem xét luân chuyển công việc.'}
        ],
        'Dilemma (Cần cải thiện)': [
          {'idNhanVien': 8, 'hoTen': 'Đinh Tuấn Kiệt', 'email': 'nv08@company.com', 'diemKpi': 2.8, 'diemNangLuc': 3.1, 'diemChung': 2.92, 'deXuat': 'Thiết lập kế hoạch cải thiện hiệu suất công việc (PIP) thời hạn 3 tháng.'}
        ],
        'Risk (Nguy cơ đào thải)': [
          {'idNhanVien': 9, 'hoTen': 'Phan Thanh Mai', 'email': 'nv09@company.com', 'diemKpi': 2.2, 'diemNangLuc': 2.1, 'diemChung': 2.16, 'deXuat': 'Cảnh báo nghiêm túc về hiệu suất; xem xét tinh giản hoặc bố trí lại.'}
        ],
      }
    };
  }

  List<Map<String, dynamic>> _getMockAllAiRisks() {
    return [
      {'idNhanVien': 8, 'hoTen': 'Đinh Tuấn Kiệt', 'tyLeRuiRo': 78.5, 'mucDoCanhBao': 'HIGH', 'nguyenNhanChinh': 'Khoảng cách xa (18km), tăng ca nhiều, 3 năm chưa thăng chức'},
      {'idNhanVien': 9, 'hoTen': 'Phan Thanh Mai', 'tyLeRuiRo': 64.0, 'mucDoCanhBao': 'HIGH', 'nguyenNhanChinh': 'Hiệu suất giảm sút, mức độ hài lòng môi trường thấp'},
      {'idNhanVien': 2, 'hoTen': 'Phạm Minh Tuấn', 'tyLeRuiRo': 45.0, 'mucDoCanhBao': 'MEDIUM', 'nguyenNhanChinh': 'Khoảng cách đi làm xa (12km), chưa thăng chức'},
      {'idNhanVien': 1, 'hoTen': 'Hoàng Văn Thắng', 'tyLeRuiRo': 12.5, 'mucDoCanhBao': 'LOW', 'nguyenNhanChinh': 'Chỉ số ổn định, thâm niên và gắn bó cao'},
    ];
  }

  List<Map<String, dynamic>> _getMockIotLogs() {
    return [
      {'thoiGian': '07:55:12', 'maNhanVien': '1001', 'hoTen': 'Hoàng Văn Thắng', 'phongBan': 'CNTT', 'trangThai': 'ON_TIME', 'ghiChu': 'Đúng giờ (LED Xanh)'},
      {'thoiGian': '08:02:40', 'maNhanVien': '1002', 'hoTen': 'Phạm Minh Tuấn', 'phongBan': 'CNTT', 'trangThai': 'LATE', 'ghiChu': 'Đi muộn 2 phút (LED Vàng)'},
      {'thoiGian': '07:48:30', 'maNhanVien': '1003', 'hoTen': 'Đỗ Thu Hà', 'phongBan': 'CNTT', 'trangThai': 'ON_TIME', 'ghiChu': 'Đúng giờ (LED Xanh)'},
      {'thoiGian': '07:59:15', 'maNhanVien': '1004', 'hoTen': 'Vũ Đức Nam', 'phongBan': 'CNTT', 'trangThai': 'ON_TIME', 'ghiChu': 'Đúng giờ (LED Xanh)'},
    ];
  }

  DssResult _getMockDssResult(int idNhanVien) {
    if (idNhanVien == 1) {
      return DssResult(
        idNhanVien: 1,
        hoTen: 'Hoàng Văn Thắng',
        idPhieuDanhGia: 1,
        tongDiemKpi: 4.8,
        tongDiemNangLuc: 4.5,
        diemDanhGiaChung: 4.68,
        viTri9Box: 'Star (Ngôi sao)',
        deXuat: 'Quy hoạch cán bộ nguồn cấp tốc, đề xuất thăng chức và tăng 15-20% lương cơ bản.',
        ngayTinhToan: DateTime.now().toIso8601String(),
      );
    } else {
      return DssResult(
        idNhanVien: idNhanVien,
        hoTen: 'Nhân Viên Mẫu #$idNhanVien',
        idPhieuDanhGia: idNhanVien,
        tongDiemKpi: 3.8,
        tongDiemNangLuc: 3.6,
        diemDanhGiaChung: 3.72,
        viTri9Box: 'Core Player (Trụ cột công ty)',
        deXuat: 'Giữ vững vị trí nòng cốt, áp dụng chính sách khen thưởng quý đều đặn.',
        ngayTinhToan: DateTime.now().toIso8601String(),
      );
    }
  }

  AiRisk _getMockAiRisk(int idNhanVien) {
    if (idNhanVien == 1) {
      return AiRisk(
        idNhanVien: 1,
        tyLeRuiRo: 12.5,
        mucDoCanhBao: 'LOW',
        nguyenNhanChinh: 'Các chỉ số ổn định, thâm niên và khoảng cách làm việc phù hợp, độ hài lòng cao.',
        ngayDuBao: DateTime.now().toIso8601String(),
      );
    } else {
      return AiRisk(
        idNhanVien: idNhanVien,
        tyLeRuiRo: 45.0,
        mucDoCanhBao: 'MEDIUM',
        nguyenNhanChinh: 'Khoảng cách đi làm xa, số giờ làm thêm có xu hướng tăng.',
        ngayDuBao: DateTime.now().toIso8601String(),
      );
    }
  }

  List<TieuChiKpi> _getMockKpis() {
    return [
      TieuChiKpi(
        idTieuChi: 1,
        idNhomTieuChi: 1,
        tenTieuChi: 'Tiến độ hoàn thành Sprint / Task đúng Deadline',
        donViTinh: '%',
        chiTieuMucTieu: 95.0,
        moTa: 'Tỷ lệ đầu việc bàn giao chuẩn tiến độ không bị trễ hạn',
      ),
      TieuChiKpi(
        idTieuChi: 2,
        idNhomTieuChi: 1,
        tenTieuChi: 'Chất lượng bàn giao & Tỷ lệ lỗi (Defect Rate)',
        donViTinh: '%',
        chiTieuMucTieu: 98.0,
        moTa: 'Sản phẩm qua QA nghiệm thu đạt chuẩn không phát sinh lỗi nghiêm trọng',
      ),
      TieuChiKpi(
        idTieuChi: 3,
        idNhomTieuChi: 2,
        tenTieuChi: 'Đóng góp sáng kiến cải tiến quy trình công việc',
        donViTinh: 'Sáng kiến',
        chiTieuMucTieu: 2.0,
        moTa: 'Đề xuất giải pháp tối ưu hóa hiệu suất nhóm hoặc doanh nghiệp',
      ),
    ];
  }

  // =========================================================================
  // CHỨC NĂNG NHẬP HỒ SƠ NHÂN VIÊN TỪ PDF (CHỈ DÀNH CHO ADMIN)
  // =========================================================================
  Future<Uint8List?> downloadSampleEmployeePdf() async {
    try {
      final res = await http
          .get(
            Uri.parse('$baseUrl/api/nhan-vien/import-pdf/sample'),
            headers: {'ngrok-skip-browser-warning': 'true'},
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        return res.bodyBytes;
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>> previewImportEmployeePdf({
    required Uint8List bytes,
    required String fileName,
    required String role,
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/api/nhan-vien/import-pdf/preview'),
      );
      request.headers['X-User-Role'] = role;
      request.headers['ngrok-skip-browser-warning'] = 'true';
      request.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: fileName),
      );
      final streamed = await request.send().timeout(const Duration(seconds: 15));
      final body = await streamed.stream.bytesToString();
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
      return {'success': false, 'message': 'Phản hồi không hợp lệ từ server'};
    } catch (e) {
      return {
        'success': false,
        'message': 'Không kết nối được Backend ($baseUrl): $e',
      };
    }
  }

  Future<Map<String, dynamic>> confirmImportEmployeePdf({
    required List<Map<String, dynamic>> employees,
    required String role,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/nhan-vien/import-pdf/confirm'),
            headers: {
              'Content-Type': 'application/json',
              'X-User-Role': role,
              'ngrok-skip-browser-warning': 'true',
            },
            body: jsonEncode(employees),
          )
          .timeout(const Duration(seconds: 15));
      final decoded = jsonDecode(res.body);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
      return {'success': false, 'message': 'Phản hồi không hợp lệ'};
    } catch (e) {
      return {'success': false, 'message': 'Lỗi lưu dữ liệu: $e'};
    }
  }
}
