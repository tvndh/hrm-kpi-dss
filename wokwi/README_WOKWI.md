# HƯỚNG DẪN MÔ PHỎNG TRẠM CHẤM CÔNG IOT (WOKWI ESP32)

Trạm chấm công & giám sát kỷ luật thông minh mô phỏng trên nền tảng **Wokwi** kết nối trực tiếp với máy chủ **Spring Boot (Cổng 8089)** và cơ sở dữ liệu **SQL Server**.

---

## 📌 1. Các Linh Kiện Phần Cứng Mô Phỏng
1. **ESP32 DevKit v1**: Bộ điều khiển trung tâm, kết nối mạng `Wokwi-GUEST`.
2. **Keypad 4x4**: Bàn phím ma trận nhập mã nhân viên (ví dụ `101#`, `102#`).
3. **LCD 16x2 (I2C)**: Hiển thị thời gian thực, nhiệt độ phòng, tên nhân viên và trạng thái (*"CHECK-IN ĐÚNG GIỜ"*, *"ĐI TRỄ 15 PHÚT"*).
4. **2 Đèn LED**:
   - **Xanh (GPIO 2)**: Chấm công thành công, đúng giờ.
   - **Đỏ (GPIO 4)**: Đi trễ hoặc sai mã.
5. **Còi Buzzer (GPIO 5)**: Bíp 1 tiếng khi đúng giờ, bíp 3 tiếng cảnh báo khi đi trễ.
6. **Cảm biến DHT22 (GPIO 15)**: Đo nhiệt độ và độ ẩm phòng làm việc gửi về Dashboard.

---

## 🚀 2. Cách Chạy Mô Phỏng Trên Wokwi (2 Phút)

### Cách A: Mở Trực Tiếp Trên Trình Duyệt Wokwi
1. Truy cập: [https://wokwi.com/projects/new/esp32](https://wokwi.com/projects/new/esp32)
2. Copy toàn bộ nội dung file [`sketch.ino`](file:///e:/demo_do_an/wokwi/sketch.ino) dán vào tab **sketch.ino**.
3. Copy toàn bộ nội dung file [`diagram.json`](file:///e:/demo_do_an/wokwi/diagram.json) dán vào tab **diagram.json**.
4. Vào tab **Library Manager** (biểu tượng sách) hoặc tab **libraries.txt**, thêm các thư viện:
   - `LiquidCrystal_I2C`
   - `Keypad`
   - `DHT sensor library`
   - `ArduinoJson`
5. Nhấn nút **Play ▶** để bắt đầu mô phỏng!

### Cách B: Thử Nghiệm Ngay Trên Giao Diện Web
Dự án đã tích hợp sẵn **Bảng Điều Khiển Trạm IoT Ảo** ngay trong Web Admin Dashboard (`http://localhost:8089`), cho phép bạn bấm nút quét thẻ test ngay mà không cần mở tab trình duyệt Wokwi riêng!

---

## ⚡ 3. Thao Tác Chấm Công Mẫu Trên Bàn Phím
* **Nhập `101#`**: Nhân viên Hoàng Văn Thắng $\rightarrow$ LCD báo *"CHECK-IN ĐÚNG GIỜ"*, LED Xanh sáng, Buzzer kêu 1 tiếng ngắn.
* **Nhập `102#`**: Nhân viên Phạm Minh Tuấn $\rightarrow$ LCD báo *"ĐI TRỄ 15 PHÚT"*, LED Đỏ sáng, Buzzer kêu 3 tiếng cảnh báo.
* **Nhấn phím `*`**: Xóa mã vừa nhập để gõ lại.

---

## 🔗 4. Kết Nối Mạng Wokwi Với Spring Boot Local
* **API Check-in / Check-out**: `POST /api/iot/attendance`
  - Header: `X-API-Key: HRM_IOT_SECRET_2026`
  - Body: `{"employeeCode": "101", "deviceId": "WOKWI_STATION_01", "temperature": 26.5, "humidity": 60}`
* **Tự động liên kết KPI**: Điểm chuyên cần (100 điểm - 5 điểm/lần trễ) được khóa tự động vào tiêu chí Kỷ luật trong đánh giá KPI, loại bỏ hoàn toàn việc nhân viên tự chấm điểm chuyên cần gian lận!
