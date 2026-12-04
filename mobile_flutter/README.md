# HRM KPI DSS - ỨNG DỤNG DI ĐỘNG FLUTTER (ANDROID STUDIO)

Ứng dụng di động quản trị nhân sự, đánh giá hiệu suất KPI, khung năng lực ASK và hỗ trợ ra quyết định phân loại nhân tài 9-Box kết hợp cảnh báo rủi ro nghỉ việc AI được xây dựng bằng **Flutter 3.x (Dart 3.x)**, hỗ trợ mở và lập trình toàn diện trên **Android Studio**.

---

## 📱 1. Các Tính Năng Nổi Bật của Ứng Dụng Flutter

1. **Đăng nhập Hệ thống:**
   - Kết nối trực tiếp API Backend Spring Boot (`/api/nhan-vien/danh-sach`).
   - Hỗ trợ tài khoản mẫu nhanh: `nv01` (Star), `nv02` (High-Potential), `nv03` (Core Player). Mật khẩu mặc định: `123456`.
   - Có cơ chế **Offline Demo Mode** giúp thuyết minh/bảo vệ đồ án mượt mà ngay cả khi chưa khởi động SQL Server hoặc mạng gặp sự cố.

2. **Trang Chủ (Home Dashboard):**
   - Thẻ định danh nhân viên: Họ tên, avatar viết tắt, email, mã nhân viên.
   - 4 ô chỉ số nhân sự: Thâm niên công ty, Tổng năm kinh nghiệm, Thâm niên cùng chức vụ, Khoảng cách đi làm.
   - Thẻ kết quả DSS: Phân hạng 9-Box, Điểm KPI (60%), Điểm ASK (40%), Điểm tổng hợp DSS, Khuyến nghị chính sách nhân sự.
   - Thẻ phân tích AI: Xác suất rủi ro nghỉ việc từ mô hình Machine Learning Random Forest, nhãn cảnh báo (LOW / MEDIUM / HIGH) và nguyên nhân chính.

3. **Tự Đánh Giá Hiệu Suất (Self-Evaluation):**
   - Đánh giá KPI công việc định lượng theo thang điểm 1-5 sao.
   - Đánh giá Khung năng lực chuẩn ASK (Knowledge - Skill - Attitude).
   - Nhập phản hồi và nguyện vọng bồi dưỡng đào tạo.
   - Tự động tính toán điểm DSS theo công thức: $S = 0.6 \times KPI + 0.4 \times ASK$.

4. **Báo Cáo Đánh Giá & DSS (Decision Support System):**
   - Banner phân loại nhân tài chuẩn quốc tế (Star, High Potential, Core Player, v.v.).
   - Đề xuất chính sách nhân tài: Thăng chức, tăng 15-20% lương, quy hoạch cán bộ nguồn, kế hoạch PIP.
   - Thanh đo trực quan 3 khía cạnh năng lực ASK.
   - **Ma trận 9-Box trực quan:** Bảng 3x3 làm nổi bật vị trí nhân sự hiện tại (*📍 BẠN Ở ĐÂY*).

5. **Cấu Hình Mạng & Server Backend:**
   - Cung cấp sẵn các nút chọn nhanh:
     - `http://10.0.2.2:8089` (Dành cho **Android Studio Emulator**)
     - `http://localhost:8089` (Dành cho Web Chrome / Desktop Windows)
     - `http://192.168.1.x:8089` (Dành cho Điện thoại Android thật cắm cáp hoặc chung mạng Wifi)
   - Nút **Kiểm tra kết nối (Ping API)** đo độ trễ ms thời gian thực.

---

## 🛠️ 2. Hướng Dẫn Mở & Chạy Trên Android Studio

### Cách 1: Mở trực tiếp dự án Flutter trong Android Studio (Khuyên dùng)
1. Mở phần mềm **Android Studio**.
2. Chọn **File** ➔ **Open...**
3. Tìm và chọn thư mục: `e:\demo_do_an\mobile_flutter` (thư mục này đã có sẵn tệp cấu hình `.idea` và file `.iml`).
4. Nhấn **OK**.
5. Đợi Android Studio hoàn tất việc index và đồng bộ Gradle.
6. Trên thanh công cụ trên cùng của Android Studio:
   - Chọn thiết bị máy ảo Android Emulator (ví dụ: *Pixel 7 Pro API 34*) hoặc điện thoại thật.
   - Chọn tệp khởi chạy: `lib/main.dart`.
   - Nhấn nút **Run ▶** (hoặc `Shift + F10`) để ứng dụng biên dịch và hiển thị trên màn hình máy ảo.

### Cách 2: Mở tầng Android Native trong Android Studio
Nếu muốn cấu hình sâu Gradle hoặc Manifest:
1. Mở Android Studio ➔ **File** ➔ **Open...**
2. Chọn thư mục con: `e:\demo_do_an\mobile_flutter\android`.
3. Android Studio sẽ mở dưới dạng dự án thuần Android Native với đầy đủ Gradle wrapper và SDK tools.

---

## ⚡ 3. Chạy Ứng Dụng Bằng Dòng Lệnh (CLI)

Tại thư mục `mobile_flutter`:
```bash
cd e:\demo_do_an\mobile_flutter
flutter run
```
- Để kiểm thử nhanh trên trình duyệt Chrome:
  ```bash
  flutter run -d chrome
  ```
- Để chạy trên thiết bị giả lập Android Emulator cụ thể:
  ```bash
  flutter run -d emulator
  ```

---

## 🌐 4. Lưu Ý Quan Trọng Về Kết Nối Mạng Backend

1. **Khi chạy trên Android Emulator:**
   - Hệ điều hành Android máy ảo dùng địa chỉ IP `10.0.2.2` để truy cập vào máy tính chủ (Host PC). Do đó, ứng dụng đã được cấu hình mặc định là `http://10.0.2.2:8089`.
2. **Khi chạy trên Điện thoại Android thật:**
   - Đảm bảo điện thoại và máy tính kết nối chung mạng Wi-Fi.
   - Mở Command Prompt trên máy tính, gõ `ipconfig` để lấy địa chỉ IPv4 (ví dụ: `192.168.1.15`).
   - Vào màn hình **Cài Đặt** trong ứng dụng mobile, đổi thành `http://192.168.1.15:8089` và nhấn **Kiểm Tra Kết Nối**.
3. **Quyền truy cập mạng:**
   - Tệp `AndroidManifest.xml` đã được bổ sung sẵn các quyền:
     - `<uses-permission android:name="android.permission.INTERNET"/>`
     - `<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>`
     - `android:usesCleartextTraffic="true"` (cho phép gọi HTTP nội bộ không cần SSL).

---

## 📂 5. Cấu Trúc Thư Mục Dự Án

```
mobile_flutter/
├── android/                   # Tầng mã nguồn Android Native (Gradle, Manifest, Kotlin MainActivity)
├── lib/
│   ├── main.dart              # Khởi tạo App & Điều hướng luồng đăng nhập / các tab
│   ├── models/                # Thực thể dữ liệu mô hình hóa (NhanVien, DssResult, AiRisk, TieuChiKpi)
│   ├── services/              # Tầng gọi HTTP API Spring Boot & cơ chế Fallback Offline
│   ├── theme/                 # Bảng màu thương hiệu hiện đại chuẩn Material 3
│   └── screens/
│       ├── login_screen.dart           # Giao diện Đăng nhập tài khoản & chọn nhanh nv01, nv02, nv03
│       ├── main_navigation_screen.dart # Thanh điều hướng NavigationBar 4 tab hiện đại
│       ├── home_screen.dart            # Trang chủ: Tổng quan hồ sơ, 9-Box DSS, AI rủi ro nghỉ việc
│       ├── evaluation_screen.dart      # Biểu mẫu tự đánh giá KPI định lượng & năng lực ASK
│       ├── result_screen.dart          # Báo cáo DSS chi tiết, chính sách nhân sự & Ma trận 9-Box
│       └── settings_screen.dart        # Cấu hình IP máy chủ Backend & Ping API thời gian thực
└── pubspec.yaml               # Danh mục thư viện phụ thuộc (http, cupertino_icons)
```
