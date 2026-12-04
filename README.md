# HRM KPI DSS - HỆ THỐNG QUẢN TRỊ NHÂN SỰ, ĐÁNH GIÁ KPI/ASK TÍCH HỢP 4 MÔ HÌNH AI & IOT WOKWI

> **Đồ án Chuyên ngành (HCMUNRE):** Xây dựng hệ sinh thái quản trị nhân sự toàn diện kết hợp **Đánh giá KPI & Khung năng lực ASK**, **Hệ hỗ trợ ra quyết định Ma trận 9-Box (DSS)**, **Bộ 4 mô hình Trí tuệ nhân tạo (AI Multi-Model)**, **Trạm chấm công IoT ESP32 (Wokwi)** và **Nhập/Xuất báo cáo PDF** trên cả **Web Dashboard** lẫn **Mobile App Flutter**.

[![Java](https://img.shields.io/badge/Java-21%20(LTS)-ED8B00?style=for-the-badge&logo=openjdk&logoColor=white)](https://learn.microsoft.com/en-us/java/openjdk/)
[![Spring Boot](https://img.shields.io/badge/Spring_Boot-4.1.2-6DB33F?style=for-the-badge&logo=spring-boot&logoColor=white)](https://spring.io/projects/spring-boot)
[![FastAPI](https://img.shields.io/badge/FastAPI-Python_3.13-009688?style=for-the-badge&logo=fastapi&logoColor=white)](https://fastapi.tiangolo.com/)
[![Flutter](https://img.shields.io/badge/Flutter-3.50%20%2F%20Dart-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev/)
[![SQL Server](https://img.shields.io/badge/Microsoft_SQL_Server-1433-CC292B?style=for-the-badge&logo=microsoft-sql-server&logoColor=white)](https://www.microsoft.com/sql-server)
[![Scikit-Learn](https://img.shields.io/badge/Scikit--Learn-4_AI_Models-F7931E?style=for-the-badge&logo=scikit-learn&logoColor=white)](https://scikit-learn.org/)
[![Wokwi IoT](https://img.shields.io/badge/IoT-Wokwi_ESP32-00979D?style=for-the-badge&logo=espressif&logoColor=white)](https://wokwi.com/)

---

## 📌 1. Giới thiệu Đề tài & Mục tiêu

Dự án **HRM KPI DSS** giải quyết đồng bộ 4 bài toán trong quản trị nguồn nhân lực hiện đại:
1. **Đánh giá hiệu suất & năng lực đa chiều (Enterprise Workflow):** Kết hợp kết quả công việc định lượng (**KPI - 60%**) và khung năng lực chuẩn quốc tế (**ASK: Knowledge – Skill – Attitude - 40%**) kèm chế độ **Thẩm định độc lập (Blind Evaluation)** giữa Nhân viên và Trưởng phòng.
2. **Hỗ trợ ra quyết định nhân tài (DSS - Ma trận 9-Box):** Tự động tính điểm tổng hợp và ánh xạ nhân sự vào 9 nhóm nhân tài (*Star*, *High Potential*, *Core Player*, *Risk*...) để Ban Giám đốc phê duyệt quyết sách thăng chức, đào tạo hoặc cải thiện hiệu suất (PIP).
3. **Cảnh báo & Tư vấn bằng Trí tuệ nhân tạo (4 Mô hình AI + Chatbot):** Tích hợp dự báo nghỉ việc (**Random Forest** có giải thích XAI), gợi ý khóa học cá nhân hóa (**KNN**), phát hiện thiên vị chấm điểm (**Isolation Forest**), phân tích cảm xúc phản hồi 360° (**NLP**) và Trợ lý Chat AI.
4. **Số hóa chấm công IoT & Nghiệp vụ PDF:** Nhận log quẹt thẻ realtime từ mạch **ESP32 trên Wokwi** (đồng bộ qua Web/Ngrok) để tự động khóa điểm chuyên cần KPI, kết hợp **Admin nhập hồ sơ từ PDF** và **xuất báo cáo PDF** trên cả Web và Mobile Flutter.

---

## 📸 2. Hình ảnh Demo Giao diện

### Giao diện Web (Spring Boot Dashboard)

| Ma trận 9-Box & Quyết sách DSS | Dự báo Nguy cơ Nghỉ việc (AI Random Forest & XAI) | Trạm IoT Chấm công Wokwi & Live Logs |
| :---: | :---: | :---: |
| ![Ma trận 9-Box Web](test_screenshots/03_dss_9box_grid.png) | ![AI Dự báo nghỉ việc Web](test_screenshots/07_ai_model1_turnover_risk.png) | ![Trạm IoT Wokwi Web](test_screenshots/06_iot_wokwi_attendance_station.png) |

### Giao diện Mobile App (Flutter)

| Trạm IoT Wokwi & Keypad 4x4 | Trung tâm 4 Mô hình AI | Trợ lý Chatbot AI Điều hành |
| :---: | :---: | :---: |
| <img src="test_screenshots/06_iot_attendance_screen.png" width="260" alt="Trạm IoT Flutter"> | <img src="test_screenshots/07_ai_hub_screen.png" width="260" alt="Trung tâm AI Flutter"> | <img src="test_screenshots/08_ai_chat_assistant_screen.png" width="260" alt="AI Chatbot Flutter"> |

---

## 🏗️ 3. Kiến trúc Hệ thống Tổng thể

```text
+---------------------------------------------------------------------------------------------------+
|                                   CLIENT & THIẾT BỊ ĐẦU CUỐI                                      |
|                                                                                                   |
|   +-------------------------------+   +-------------------------------+   +-------------------+   |
|   |       Web Dashboard           |   |      Mobile App (Flutter)     |   |   Trạm IoT Wokwi  |   |
|   |   HTML5 / JS ES6 / Chart.js   |   |   Android / Chrome / Dart 3   |   |   ESP32 DevKit    |   |
|   |  http://localhost:8089        |   |  10.0.2.2:8089 (Emulator)     |   |  (Web Mock/Ngrok) |   |
|   +---------------+---------------+   +---------------+---------------+   +---------+---------+   |
+-------------------|-----------------------------------|-----------------------------|-------------+
                    | (HTTP REST / JSON)                |                             | (JSON via Ngrok HTTPS)
                    +-----------------------------------+-----------------------------+
                                                        |
+-------------------------------------------------------v-------------------------------------------+
|                         CORE BACKEND & DSS ENGINE (Spring Boot 4.1.2 / Java 21)                   |
|                                           Port: 8089                                              |
|                                                                                                   |
|  - AuthController (/api/auth)         : Đăng nhập, đăng ký, phân quyền 4 vai trò                  |
|  - NhanVienController (/api/nhan-vien): Hồ sơ nhân sự & Admin nhập PDF (Apache PDFBox 3.0.3)      |
|  - KpiController (/api/kpi)           : Tạo kỳ, phát hành phiếu, tự chấm & quản lý duyệt          |
|  - DssController (/api/dss)           : Tính điểm 60/40, phân loại Ma trận 9-Box & quyết sách     |
|  - IotController (/api/iot)           : Nhận log chấm công ESP32 & đồng bộ điểm chuyên cần KPI    |
|  - AiController (/api/ai)             : Điều phối 4 mô hình AI & Chatbot AI                       |
+-------------------------+-------------------------------------------------------+-----------------+
                          | (Spring Data JPA)                                     | (HTTP REST)
                          v                                                       v
+-------------------------+-----------------+                   +-----------------+-----------------+
|           DATABASE RELATIONAL             |                   |      AI MICROSERVICE (Python)     |
|     Microsoft SQL Server (Port 1433)      |                   |         FastAPI (Port 8000)       |
|                                           |                   |                                   |
|  - Database: HRM_KPI_DSS                  |                   |  1. Random Forest (Nghỉ việc)     |
|  - 14 Bảng dữ liệu quan hệ chuẩn 3NF      |                   |  2. KNN (Gợi ý đào tạo)           |
|  - 50+ hồ sơ nhân sự mẫu + dữ liệu AI     |                   |  3. Isolation Forest (Thiên vị)   |
|                                           |                   |  4. NLP Sentiment & Chatbot       |
+-------------------------------------------+                   +-----------------------------------+
```

---

## 🗄️ 4. Cơ sở Dữ liệu Quan hệ (`HRM_KPI_DSS`)

Cơ sở dữ liệu Microsoft SQL Server (`HRM_KPI_DSS`) được ánh xạ từ các JPA Entity trong [kpi-dss/src/main/java/com/hrm/kpi_dss/entity](kpi-dss/src/main/java/com/hrm/kpi_dss/entity) gồm các bảng nghiệp vụ:

| Nhóm | Bảng dữ liệu chính | Chức năng |
| :--- | :--- | :--- |
| **Tổ chức & Nhân sự** | `phong_ban`, `chuc_vu`, `vai_tro`, `nhan_vien` | Cơ cấu tổ chức, phân quyền 4 vai trò và hồ sơ 50+ nhân sự (nhân trắc, thâm niên, khoảng cách đi làm). |
| **KPI & Năng lực ASK** | `khung_nang_luc`, `nhom_tieu_chi`, `tieu_chi_kpi`, `ky_danh_gia`, `phieu_danh_gia`, `chi_tiet_danh_gia` | Bộ tiêu chí KPI (60%), khung năng lực ASK (`Knowledge`, `Skill`, `Attitude` - 40%), kỳ và chi tiết phiếu đánh giá. |
| **DSS & AI Analytics** | `quy_tac_dss`, `ket_qua_dss`, `du_bao_nghi_viec_ai` | Quy tắc trọng số, xếp loại 9-Box, khuyến nghị quyết sách DSS và lịch sử dự báo rủi ro nghỉ việc (`LOW`/`MEDIUM`/`HIGH`). |
| **IoT Chấm công** | Dữ liệu nhật ký quẹt thẻ & cảm biến | Đồng bộ trạng thái đúng giờ/trễ từ ESP32 Wokwi về `IotController` (`/api/iot/logs`, `/api/iot/kpi-sync`). |

Script dữ liệu mẫu:
- [kpi-dss/insert_50_nhan_vien.sql](kpi-dss/insert_50_nhan_vien.sql) — Nạp 50 hồ sơ nhân sự mẫu (`nv01` $\rightarrow$ `nv50`)
- [kpi-dss/seed_kpi_dss_ai_data.sql](kpi-dss/seed_kpi_dss_ai_data.sql) — Nạp khung năng lực ASK và dữ liệu dự báo AI mẫu

---

## 🚀 5. Các Tính Năng Chính

### 1. Động cơ DSS & Quy trình Đánh giá Enterprise
- **Công thức tổng hợp:**
  $$\text{Score}_{\text{DSS}} = 0.6 \times \text{KPI} + 0.4 \times \text{ASK}$$
- **Quy trình 4 bước khép kín:**
  1. **Giám đốc** tạo kỳ đánh giá và phát hành phiếu hàng loạt.
  2. **Nhân viên** tự chấm KPI & ASK trên Web hoặc Mobile Flutter (điểm chuyên cần IoT được khóa tự động).
  3. **Trưởng phòng** thẩm định ở chế độ **Đánh giá độc lập (Blind Evaluation)** (ẩn điểm tự chấm của nhân viên để tránh thiên kiến), nhập nhận xét và duyệt hoặc trả lại.
  4. **DSS Engine** tự động tính điểm tổng hợp, xếp vị trí **Ma trận 9-Box** và đưa ra khuyến nghị quyết sách.

### 2. Bộ 4 Mô hình AI & Chatbot Trợ lý (`ai-service`)
1. **Dự báo nguy cơ nghỉ việc (Random Forest):** Huấn luyện bằng [ai-service/train_model.py](ai-service/train_model.py) với 9 đặc trưng nhân trắc & thâm niên theo chuẩn IBM HR Analytics, đi kèm lời giải thích nguyên nhân rủi ro (Explainable AI).
2. **Gợi ý đào tạo cá nhân hóa (KNN):** Tính khoảng trống năng lực (Competency Gap) giữa điểm hiện tại và điểm chuẩn ASK để gợi ý khóa học phù hợp kèm % độ khớp.
3. **Phát hiện bất thường & thiên vị (Isolation Forest):** Đối soát giữa KPI thực tế và điểm ASK quản lý chấm để cắm cờ đỏ (*Over-rated* / *Under-rated*).
4. **Phân tích cảm xúc 360° (NLP) & AI Chat:** Phân loại sắc thái nhận xét (*Tích cực / Tiêu cực / Trung tính*), kiểm tra trực tiếp theo văn bản nhập vào và hỏi đáp trợ lý AI trên cả Web và Flutter.

### 3. Trạm IoT Chấm công ESP32 (`wokwi/`)
- Tích hợp ngay trên Web tab **`⏱️ Trạm IoT Wokwi`** với 2 chế độ: **Mô phỏng nhanh trên Web** và **Nhúng mạch Wokwi trực tiếp** (`wokwi.com` qua `iframe`).
- Mã nguồn phần cứng nằm tại [wokwi/sketch.ino](wokwi/sketch.ino), [wokwi/diagram.json](wokwi/diagram.json), [wokwi/libraries.txt](wokwi/libraries.txt) và hướng dẫn tại [wokwi/README_WOKWI.md](wokwi/README_WOKWI.md).
- Khi kết hợp **Ngrok** (`ngrok http 8089`), mạch ESP32 trên Wokwi gửi log quẹt thẻ HTTPS trực tiếp về Spring Boot và đồng bộ lên cả Web lẫn Mobile.

### 4. Nhập & Xuất PDF Đa Nền Tảng
- **Nhập hồ sơ PDF (Chỉ quyền `ADMIN`):**
  - Sử dụng **Apache PDFBox 3.0.3** ở Backend ([PdfNhanVienService.java](kpi-dss/src/main/java/com/hrm/kpi_dss/service/PdfNhanVienService.java)) để bóc tách thông tin nhân sự từ file PDF (tải PDF mẫu $\rightarrow$ đọc & xem trước $\rightarrow$ xác nhận lưu hàng loạt).
  - Nút **`📥 Nhập PDF`** chỉ hiển thị cho vai trò `ADMIN` trên cả Web và màn hình Nhân sự của Flutter.
- **Xuất báo cáo PDF (Tất cả vai trò):**
  - **Web:** Xuất PDF Báo cáo tổng hợp BOD, Ma trận 9-Box, Danh sách nhân sự, Nhật ký chấm công IoT và Phiếu đánh giá cá nhân.
  - **Mobile Flutter:** Xuất PDF bằng thư viện `pdf` + `printing` (Báo cáo BOD, Danh sách nhân sự, Nhật ký IoT, Phiếu đánh giá / Báo cáo DSS cá nhân).

### 5. Phân quyền 4 Vai trò (RBAC)
| Vai trò | Quyền hạn chính |
| :--- | :--- |
| **👑 Quản trị viên (`ADMIN`)** | Toàn quyền hệ thống, **đặc quyền Nhập hồ sơ PDF**, vận hành IoT Wokwi, xem điều hành & 4 AI. |
| **👔 Ban Giám đốc (`GIAM_DOC` / `bgd`)** | Dashboard Executive, Ma trận 9-Box, phê duyệt quyết sách DSS, 4 mô hình AI, tạo kỳ & phát hành phiếu, xuất PDF. |
| **📋 Trưởng phòng (`TRUONG_PHONG`)** | Duyệt phiếu nhân viên (Blind Evaluation), xem cảnh báo thiên vị, Ma trận 9-Box và xuất PDF. |
| **👤 Nhân viên (`NHAN_VIEN`)** | Ẩn toàn bộ tab/thống kê nhạy cảm của lãnh đạo; chấm công IoT, tự chấm KPI/ASK, xem gợi ý khóa học KNN, xuất phiếu PDF cá nhân. |

---

## 🌐 6. Danh mục RESTful API Chính (Backend Port `8089`)

| Phân hệ | Phương thức | Endpoint | Chức năng |
| :--- | :---: | :--- | :--- |
| **Xác thực** | `POST` | `/api/auth/login` | Đăng nhập tài khoản |
| | `POST` | `/api/auth/register` | Đăng ký người dùng mới |
| | `GET` | `/api/auth/current` | Lấy thông tin phiên hiện tại |
| **Nhân sự & PDF** | `GET` | `/api/nhan-vien/danh-sach` | Danh sách toàn bộ nhân sự |
| | `GET` | `/api/nhan-vien/{id}` | Chi tiết nhân sự theo ID |
| | `GET` | `/api/nhan-vien/import-pdf/sample` | Tải file PDF hồ sơ mẫu chuẩn |
| | `POST` | `/api/nhan-vien/import-pdf/preview` | Admin tải lên PDF để đọc & xem trước |
| | `POST` | `/api/nhan-vien/import-pdf/confirm` | Admin xác nhận lưu danh sách từ PDF |
| **KPI & ASK** | `GET` / `POST` | `/api/kpi/ky-danh-gia` | Lấy danh sách / tạo mới kỳ đánh giá |
| | `GET` | `/api/kpi/tieu-chi` | Danh mục tiêu chí KPI |
| | `GET` | `/api/kpi/khung-nang-luc/{idChucVu}` | Khung năng lực ASK theo chức vụ |
| | `POST` | `/api/kpi/phat-hanh-phieu-hang-loat` | Giám đốc phát hành phiếu hàng loạt |
| | `POST` | `/api/kpi/phieu-danh-gia/{idPhieu}/nhan-vien-nop` | Nhân viên nộp phiếu tự đánh giá |
| | `POST` | `/api/kpi/phieu-danh-gia/{idPhieu}/quan-ly-duyet` | Trưởng phòng chấm lại & duyệt phiếu |
| **DSS Engine** | `GET` | `/api/dss/matrix` | Lấy dữ liệu Ma trận 9-Box toàn công ty |
| | `GET` | `/api/dss/nhan-vien/{idNhanVien}` | Lịch sử & kết quả DSS cá nhân |
| | `POST` | `/api/dss/tinh-toan/{idPhieuDanhGia}` | Kích hoạt tính điểm DSS & 9-Box |
| **AI Service** | `GET` | `/api/ai/du-bao/danh-sach` | Danh sách cảnh báo nghỉ việc AI |
| | `POST` | `/api/ai/du-bao/dong-bo-toan-bo` | Quét Random Forest toàn công ty |
| | `GET` | `/api/ai/training-recommendations/{idNhanVien}` | Gợi ý khóa học cá nhân hóa (KNN) |
| | `GET` | `/api/ai/anomalies` | Cảnh báo bất thường & thiên vị (Isolation Forest) |
| | `GET` / `POST` | `/api/ai/sentiment/report`, `/sentiment/analyze` | Báo cáo & phân tích cảm xúc NLP |
| | `POST` | `/api/ai/chat` | Chatbot hỏi đáp 4 mô hình AI |
| **IoT Wokwi** | `POST` | `/api/iot/attendance` | Nhận dữ liệu chấm công từ ESP32 Wokwi |
| | `POST` | `/api/iot/heartbeat` | Cập nhật trạng thái & nhiệt độ/độ ẩm phòng |
| | `GET` | `/api/iot/logs` | Lấy nhật ký chấm công realtime |
| | `GET` | `/api/iot/kpi-sync/{idNhanVien}` | Đồng bộ điểm chuyên cần IoT sang KPI |
| **Hệ thống** | `GET` | `/api/status` | Kiểm tra trạng thái Backend & SQL Server |

---

## ⚙️ 7. Cổng Dịch Vụ, Cấu hình URL & Tài khoản Demo

### Bảng phân bổ cổng
| Dịch vụ | Công nghệ | Cổng | Địa chỉ |
| :--- | :--- | :---: | :--- |
| **Backend & Web Dashboard** | Spring Boot 4.1.2 / Java 21 | `8089` | `http://localhost:8089` |
| **AI Microservice** | Python FastAPI / Uvicorn | `8000` | `http://localhost:8000/docs` |
| **Database Server** | Microsoft SQL Server | `1433` | `localhost:1433` (DB: `HRM_KPI_DSS`) |
| **Tunnel Demo Public** | Ngrok (tùy chọn) | `8089` | URL HTTPS cấp bởi `ngrok http 8089` |

### Vị trí đổi URL kết nối (`baseUrl` / `serverUrl`) khi chạy trên môi trường khác
- **Mobile Flutter:** File [mobile_flutter/lib/services/api_service.dart](mobile_flutter/lib/services/api_service.dart) (dòng `15–28`, hàm `_getDefaultBaseUrl()` tự chọn `http://localhost:8089` trên Chrome/Desktop và `http://10.0.2.2:8089` trên Android Emulator). Khi chạy trên điện thoại thật hoặc qua Ngrok, bạn có thể sửa hàm này **hoặc đổi trực tiếp trong màn hình `Cài đặt` ngay trên App**.
- **Wokwi ESP32:** File [wokwi/sketch.ino](wokwi/sketch.ino) (dòng `34–35`, sửa `serverUrl` và `heartbeatUrl` sang link HTTPS Ngrok mới nhất khi demo mạch Wokwi trực tuyến).

### Tài khoản demo nhanh (Mật khẩu mặc định: `123456`)
- **Admin:** `admin`
- **Ban Giám đốc (BOD):** `giamdoc` (Web) / `bgd` (Mobile)
- **Trưởng phòng:** `truongphong`
- **Nhân viên:** `nv01`, `nv02`, `nv03`

---

## ⚡ 8. Hướng dẫn Cài đặt & Khởi chạy trên Máy mới

> Thực hiện tất cả lệnh bên dưới từ **thư mục gốc của repository** (`demo_do_an/`).

### Yêu cầu môi trường
- **Java JDK 21 (LTS)** (đã thiết lập `JAVA_HOME`)
- **Python 3.10+** (đã kiểm thử với Python 3.13)
- **Flutter SDK 3.x** (và Android SDK / Emulator nếu chạy Android)
- **Microsoft SQL Server** đang chạy ở cổng `1433`

### Bước 0: Khởi tạo Database & Dữ liệu mẫu (chỉ làm lần đầu)
1. Mở SQL Server Management Studio (SSMS) hoặc `sqlcmd`, tạo database trống tên `HRM_KPI_DSS`:
   ```sql
   CREATE DATABASE HRM_KPI_DSS;
   GO
   ```
2. Kiểm tra thông tin đăng nhập SQL Server (`url`, `username`, `password`) trong [kpi-dss/src/main/resources/application.yml](kpi-dss/src/main/resources/application.yml).
3. Nếu database mới hoàn toàn (chưa có bảng), tạm đổi `spring.jpa.hibernate.ddl-auto` trong `application.yml` từ `none` sang `update`, chạy Spring Boot **1 lần** để Hibernate tự tạo schema 14 bảng từ các Entity, sau đó đổi lại `none` (hoặc giữ `update`).
4. Chạy lần lượt 2 file SQL seed dữ liệu trên database `HRM_KPI_DSS`:
   - [kpi-dss/insert_50_nhan_vien.sql](kpi-dss/insert_50_nhan_vien.sql)
   - [kpi-dss/seed_kpi_dss_ai_data.sql](kpi-dss/seed_kpi_dss_ai_data.sql)

### Bước 1: Khởi chạy AI Microservice (Terminal 1 – Port `8000`)
> Model dự báo nghỉ việc đã được huấn luyện sẵn tại [ai-service/model/attrition_model.pkl](ai-service/model/attrition_model.pkl), có thể chạy ngay. Nếu muốn huấn luyện lại từ đầu, chạy `python train_model.py` trước khi bật Uvicorn.

```powershell
cd ai-service
pip install -r requirements.txt
# (Tùy chọn) Huấn luyện lại Random Forest model: python train_model.py
python -m uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

### Bước 2: Khởi chạy Spring Boot Backend & Web Dashboard (Terminal 2 – Port `8089`)
```powershell
cd kpi-dss
.\mvnw.cmd spring-boot:run
```
*(Trên macOS/Linux dùng `./mvnw spring-boot:run`. Sau khi chạy xong, mở trình duyệt tại `http://localhost:8089`).*

### Bước 3: Mở đường hầm Ngrok (Terminal 3 – Tùy chọn cho Wokwi / Demo Online)
```powershell
ngrok http 8089 --log=stdout
```

### Bước 4: Khởi chạy Mobile App Flutter (Terminal 4)
```powershell
cd mobile_flutter
flutter pub get

# Chạy trên Chrome (nhanh, không cần máy ảo Android)
flutter run -d chrome

# Hoặc chạy trên Android Emulator / thiết bị Android đã kết nối
flutter run
```

---

## 📁 9. Cấu trúc Thư mục Dự án

```text
demo_do_an/
├── ai-service/                         # Python FastAPI AI Microservice (4 mô hình AI + Chat)
│   ├── model/attrition_model.pkl       # Random Forest model đã huấn luyện sẵn
│   ├── main.py                         # FastAPI endpoints (Port 8000)
│   └── train_model.py                  # Script huấn luyện lại mô hình Random Forest
├── kpi-dss/                            # Spring Boot 4.1.2 Backend + Web Static UI
│   ├── src/main/java/com/hrm/kpi_dss/  # Controllers, Entities, Repositories, Services (PDFBox)
│   ├── src/main/resources/static/      # Web Dashboard (index.html, logo, /wokwi/)
│   ├── insert_50_nhan_vien.sql         # Dữ liệu 50 nhân viên mẫu
│   └── seed_kpi_dss_ai_data.sql        # Dữ liệu năng lực ASK & dự báo AI mẫu
├── mobile_flutter/                     # Ứng dụng di động Flutter (Android / Chrome)
│   └── lib/services/api_service.dart   # Cấu hình Base URL kết nối Backend
├── wokwi/                              # Code mạch ESP32 Wokwi (sketch.ino, diagram.json, libraries.txt)
└── test_screenshots/                   # Ảnh chụp màn hình giao diện Web & Mobile
```

---

## 🎓 10. Thông tin Tác giả & Đồ án

| Hạng mục | Thông tin |
| :--- | :--- |
| **Trường** | Trường Đại học Tài nguyên và Môi trường TP.HCM (HCMUNRE) |
| **Khoa** | Khoa Công nghệ Thông tin |
| **Đề tài** | Xây dựng hệ thống hỗ trợ ra quyết định đánh giá năng lực (KPI) và quản lý nhân sự (*HRM KPI DSS*) |
| **Sinh viên thực hiện** | **Nguyễn Dương Hồ Thạch Vũ** |
| **Mã số sinh viên (MSSV)** | `1250080234` |
| **Lớp / Khóa** | `12_ĐH_THMT` (Khóa `2023 – 2027`) |
| **Giảng viên hướng dẫn** | **ThS. Nguyễn Thanh Truyền** |
