import 'package:material_ui/material_ui.dart';

import '../models/nhan_vien.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class AiChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final String? modelType;
  final String? modelName;
  final List<String>? suggestions;

  AiChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.modelType,
    this.modelName,
    this.suggestions,
  });
}

class AiChatScreen extends StatefulWidget {
  final NhanVien? currentUser;
  final bool isExecutive;

  const AiChatScreen({super.key, this.currentUser, this.isExecutive = true});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<AiChatMessage> _messages = [];
  bool _isThinking = false;

  final List<String> _quickPrompts = [];

  @override
  void initState() {
    super.initState();
    // Khởi tạo lời chào từ Trợ Lý Ảo AI theo phân quyền RBAC
    final isExec = widget.isExecutive;
    _quickPrompts.clear();
    if (isExec) {
      _quickPrompts.addAll([
        '🎯 Ai nguy cơ nghỉ việc cao nhất?',
        '🎓 Gợi ý khóa học cho nhân viên',
        '🚩 Soi thiên vị chấm điểm',
        '💬 Cảm xúc & Sức khỏe tinh thần',
        '📊 Tóm tắt điều hành toàn công ty',
      ]);
      _messages.add(
        AiChatMessage(
          text:
              'Xin chào **${widget.currentUser?.hoTen ?? 'Ban Giám Đốc'}**! Tôi có thể hỗ trợ bạn tra cứu nhanh:\n\n'
              '• 🎯 **Rủi ro nghỉ việc:** Phát hiện nhân sự có nguy cơ rời bỏ để kịp thời giữ chân.\n'
              '• 🎓 **Kế hoạch đào tạo:** Khóa học đề xuất nâng cao kỹ năng cho đội ngũ.\n'
              '• 🚩 **Kiểm tra thiên vị:** Phát hiện các trường hợp chênh lệch điểm đánh giá bất thường.\n'
              '• 💬 **Sức khỏe tinh thần:** Đo lường cảm xúc & mức độ hài lòng của nhân sự.\n'
              '• 📊 **Báo cáo tổng quan:** Tóm tắt tình hình nhân sự toàn công ty hôm nay.\n\n'
              'Bạn có thể gõ câu hỏi hoặc bấm vào gợi ý bên dưới để tra cứu ngay! 👇',
          isUser: false,
          timestamp: DateTime.now(),
          modelType: 'GENERAL',
          modelName: 'Trợ Lý Điều Hành',
          suggestions: [
            '🎯 Ai có nguy cơ nghỉ việc cao nhất?',
            '🎓 Gợi ý khóa học cho nhân viên',
            '🚩 Kiểm tra thiên vị / trù dập điểm',
            '💬 Đánh giá cảm xúc & sức khỏe tinh thần',
            '📊 Tóm tắt tình hình công ty hôm nay',
          ],
        ),
      );
    } else {
      _quickPrompts.addAll([
        '🎓 Gợi ý khóa đào tạo cho tôi',
        '📝 Hướng dẫn cách đạt chuẩn KPI',
        '⏱️ Quy định chấm công IoT',
        '⭐ Bí quyết đạt nhóm Ngôi Sao 9-Box',
      ]);
      _messages.add(
        AiChatMessage(
          text:
              'Xin chào **${widget.currentUser?.hoTen ?? 'bạn'}**! Tôi sẵn sàng đồng hành hỗ trợ bạn phát triển sự nghiệp:\n\n'
              '• 🎓 **Gợi ý đào tạo:** Khóa học phù hợp nhất để nâng cao chuyên môn & kỹ năng mềm.\n'
              '• 📝 **Tư vấn KPI:** Hướng dẫn cách thức tự đánh giá và hoàn thành mục tiêu tháng.\n'
              '• ⏱️ **Chấm công IoT:** Quy định giờ giấc và cách tính điểm chuyên cần tự động.\n'
              '• ⭐ **Lộ trình thăng tiến:** Bí quyết phấn đấu đạt nhóm Ngôi Sao để tăng lương và thăng chức.\n\n'
              'Bạn hãy chọn một trong các gợi ý bên dưới hoặc đặt câu hỏi tự nhiên nhé! 👇',
          isUser: false,
          timestamp: DateTime.now(),
          modelType: 'EMPLOYEE_GENERAL',
          modelName: 'Trợ Lý Kỹ Năng & KPI',
          suggestions: [
            '🎓 Gợi ý khóa đào tạo cho tôi',
            '📝 Hướng dẫn cách đạt chuẩn KPI',
            '⏱️ Quy định chấm công IoT',
            '⭐ Bí quyết đạt nhóm Ngôi Sao 9-Box',
          ],
        ),
      );
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty || _isThinking) return;

    _textController.clear();

    setState(() {
      _messages.add(
        AiChatMessage(text: trimmed, isUser: true, timestamp: DateTime.now()),
      );
      _isThinking = true;
    });
    _scrollToBottom();

    try {
      final res = await _apiService.sendChatMessage(
        trimmed,
        idNhanVien: widget.currentUser?.idNhanVien,
        isExecutive: widget.isExecutive,
      );

      final reply =
          res['reply'] as String? ?? 'AI đang bận xử lý, vui lòng thử lại sau.';
      final modelType = res['modelType'] as String?;
      final modelName = res['modelName'] as String?;
      final suggestionsRaw = res['suggestions'] as List<dynamic>?;
      final suggestions = suggestionsRaw?.map((e) => e.toString()).toList();

      if (mounted) {
        setState(() {
          _messages.add(
            AiChatMessage(
              text: reply,
              isUser: false,
              timestamp: DateTime.now(),
              modelType: modelType,
              modelName: modelName,
              suggestions: suggestions,
            ),
          );
          _isThinking = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add(
            AiChatMessage(
              text: '⚠️ Không thể kết nối tới mô hình AI. Đang sử dụng chế độ dự phòng ngoại tuyến.',
              isUser: false,
              timestamp: DateTime.now(),
            ),
          );
          _isThinking = false;
        });
        _scrollToBottom();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.purple.shade100,
                shape: BoxShape.circle,
              ),
              child: const Text('🤖', style: TextStyle(fontSize: 18)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.isExecutive
                        ? 'Trợ Lý AI Điều Hành BOD'
                        : 'Trợ Lý AI Học Tập & Kỹ Năng',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    widget.isExecutive
                        ? 'Online • Trợ lý điều hành nhân sự'
                        : 'Online • Trợ lý phát triển sự nghiệp & KPI',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: 'Xóa cuộc trò chuyện',
            onPressed: () {
              setState(() {
                _messages.clear();
                _messages.add(
                  AiChatMessage(
                    text: 'Đã làm mới. Bạn cần hỏi gì? 🤖',
                    isUser: false,
                    timestamp: DateTime.now(),
                    modelType: 'GENERAL',
                    modelName: 'Trợ Lý AI',
                  ),
                );
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Quick Prompts Header
          _buildQuickPromptsBar(),
          const Divider(height: 1, thickness: 1),

          // Messages List
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              itemCount: _messages.length + (_isThinking ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _messages.length) {
                  return _buildThinkingBubble();
                }
                return _buildMessageItem(_messages[index]);
              },
            ),
          ),

          // Input Bar
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildQuickPromptsBar() {
    return Container(
      color: Colors.grey.shade50,
      padding: const EdgeInsets.symmetric(vertical: 8),
      height: 48,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        scrollDirection: Axis.horizontal,
        itemCount: _quickPrompts.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final p = _quickPrompts[index];
          return ActionChip(
            label: Text(
              p,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
            backgroundColor: Colors.white,
            side: BorderSide(color: Colors.purple.shade200),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            onPressed: () => _sendMessage(p),
          );
        },
      ),
    );
  }

  Widget _buildMessageItem(AiChatMessage msg) {
    if (msg.isUser) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(4),
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                ),
                child: Text(
                  msg.text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 14,
              backgroundColor: AppTheme.primary.withValues(alpha: 0.2),
              child: const Icon(
                Icons.person,
                size: 16,
                color: AppTheme.primary,
              ),
            ),
          ],
        ),
      );
    } else {
      // AI Message
      Color badgeColor = Colors.purple;
      IconData modelIcon = Icons.smart_toy_rounded;
      if (msg.modelType == 'TURNOVER') {
        badgeColor = AppTheme.danger;
        modelIcon = Icons.trending_down_rounded;
      } else if (msg.modelType == 'TRAINING') {
        badgeColor = AppTheme.success;
        modelIcon = Icons.school_rounded;
      } else if (msg.modelType == 'ANOMALY') {
        badgeColor = AppTheme.warning;
        modelIcon = Icons.flag_rounded;
      } else if (msg.modelType == 'SENTIMENT') {
        badgeColor = Colors.teal;
        modelIcon = Icons.chat_bubble_rounded;
      } else if (msg.modelType == 'NINE_BOX') {
        badgeColor = Colors.amber.shade800;
        modelIcon = Icons.stars_rounded;
      } else if (msg.modelType == 'KPI_GUIDE') {
        badgeColor = Colors.indigo;
        modelIcon = Icons.assignment_turned_in_rounded;
      } else if (msg.modelType == 'IOT_GUIDE') {
        badgeColor = AppTheme.secondary;
        modelIcon = Icons.fingerprint_rounded;
      }

      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: Colors.purple.shade50,
              child: const Text('🤖', style: TextStyle(fontSize: 16)),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(4),
                        topRight: Radius.circular(16),
                        bottomLeft: Radius.circular(16),
                        bottomRight: Radius.circular(16),
                      ),
                      border: Border.all(color: Colors.grey.shade200),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (msg.modelName != null) ...[
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(modelIcon, size: 14, color: badgeColor),
                              const SizedBox(width: 4),
                              Text(
                                msg.modelName!,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: badgeColor,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Divider(height: 1),
                          const SizedBox(height: 8),
                        ],
                        SelectableText(
                          msg.text,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.45,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Suggestions below AI bubble
                  if (msg.suggestions != null &&
                      msg.suggestions!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: msg.suggestions!.map((s) {
                        return InkWell(
                          onTap: () => _sendMessage(s),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.purple.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.purple.shade200),
                            ),
                            child: Text(
                              s,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.purple.shade800,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildThinkingBubble() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: Colors.purple.shade50,
            child: const Text('🤖', style: TextStyle(fontSize: 16)),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Colors.purple.shade400,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'AI đang truy vấn 4 mô hình...',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            offset: const Offset(0, -2),
            blurRadius: 4,
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: _textController,
                  textInputAction: TextInputAction.send,
                  onSubmitted: _sendMessage,
                  style: const TextStyle(fontSize: 13.5),
                  decoration: const InputDecoration(
                    hintText: 'Nhập câu hỏi cho AI',
                    hintStyle: TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.textMuted,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: Colors.purple.shade700,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => _sendMessage(_textController.text),
                child: const Padding(
                  padding: EdgeInsets.all(10),
                  child: Icon(
                    Icons.send_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
