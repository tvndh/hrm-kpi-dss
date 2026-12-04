# HRM KPI DSS – Core Backend & Web Dashboard (`kpi-dss`)

Module máy chủ lõi **Spring Boot 4.1.2 (Java 21 LTS)** phục vụ Web Dashboard, RESTful API, xử lý đánh giá KPI/ASK, tính toán Ma trận 9-Box DSS, đồng bộ IoT Wokwi ESP32, điều phối AI Microservice (`8000`) và Nhập/Xuất hồ sơ PDF (**Apache PDFBox 3.0.3**).

> Xem hướng dẫn tổng thể đa nền tảng tại [README.md](../README.md).

---

## ⚙️ Cấu hình & Cơ sở dữ liệu
- **Cổng dịch vụ:** `8089` (`http://localhost:8089`)
- **Cấu hình kết nối:** [src/main/resources/application.yml](src/main/resources/application.yml) (`jdbc:sqlserver://localhost:1433;databaseName=HRM_KPI_DSS`)
- **Script nạp dữ liệu mẫu:**
  - [insert_50_nhan_vien.sql](insert_50_nhan_vien.sql)
  - [seed_kpi_dss_ai_data.sql](seed_kpi_dss_ai_data.sql)

---

## ⚡ Chạy Backend & Kiểm thử

```powershell
# Khởi chạy Spring Boot Server (Port 8089)
.\mvnw.cmd spring-boot:run

# Chạy Unit Test (bao gồm PdfNhanVienServiceTest)
.\mvnw.cmd test
```

*(Trên macOS/Linux sử dụng `./mvnw spring-boot:run` và `./mvnw test`).*

---

## 🌐 Nhóm Controller & API Chính
- `AuthController` (`/api/auth/*`): Đăng nhập, đăng ký, thông tin phiên làm việc.
- `NhanVienController` (`/api/nhan-vien/*`): Danh sách nhân sự, tải PDF mẫu (`/import-pdf/sample`), xem trước & lưu nhập PDF cho `ADMIN` (`/import-pdf/preview`, `/import-pdf/confirm`).
- `KpiController` (`/api/kpi/*`): Kỳ đánh giá, tiêu chí KPI/ASK, phát hành phiếu hàng loạt, nhân viên nộp phiếu và quản lý chấm duyệt.
- `DssController` (`/api/dss/*`): Ma trận 9-Box (`/matrix`), kết quả DSS cá nhân và tính toán DSS.
- `IotController` (`/api/iot/*`): Tiếp nhận log chấm công ESP32 Wokwi (`/attendance`, `/heartbeat`, `/logs`, `/kpi-sync/{idNhanVien}`).
- `AiController` (`/api/ai/*`): Điều phối Random Forest, KNN, Isolation Forest, NLP Sentiment và AI Chat.
- `TestController` (`/api/status`): Kiểm tra trạng thái máy chủ và kết nối SQL Server.
