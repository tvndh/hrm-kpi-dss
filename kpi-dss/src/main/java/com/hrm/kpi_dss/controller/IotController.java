package com.hrm.kpi_dss.controller;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;

@RestController
@RequestMapping("/api/iot")
@CrossOrigin(origins = "*")
public class IotController {

    private static final String API_KEY = "HRM_IOT_SECRET_2026";
    private static final LocalTime WORK_START_TIME = LocalTime.of(8, 0);   // 08:00 sáng
    private static final LocalTime WORK_END_TIME   = LocalTime.of(17, 30);  // 17:30 chiều

    // Bộ nhớ lưu trữ nhật ký chấm công IoT thời gian thực (In-Memory + Thread-safe)
    private static final List<Map<String, Object>> attendanceLogs = new CopyOnWriteArrayList<>();
    private static final Map<String, Map<String, Object>> deviceRegistry = new ConcurrentHashMap<>();

    static {
        // Khởi tạo trạm IoT mặc định
        Map<String, Object> dev = new HashMap<>();
        dev.put("deviceId", "WOKWI_STATION_01");
        dev.put("deviceName", "Trạm Chấm Công Cổng Chính (Wokwi ESP32)");
        dev.put("location", "Cổng Chính - Tầng 1");
        dev.put("status", "ONLINE");
        dev.put("lastHeartbeat", LocalDateTime.now().format(DateTimeFormatter.ofPattern("HH:mm:ss dd/MM/yyyy")));
        dev.put("temperature", 26.5);
        dev.put("humidity", 60.0);
        deviceRegistry.put("WOKWI_STATION_01", dev);

        // Nạp sẵn vài nhật ký chấm công mẫu đầu ngày
        seedInitialLogs();
    }

    private static void seedInitialLogs() {
        attendanceLogs.add(createLogEntry("1", "Hoàng Văn Thắng", "07:52:14", "CHECK-IN", 0, "ĐÚNG GIỜ", 26.2, 62.0));
        attendanceLogs.add(createLogEntry("3", "Đỗ Thu Hà", "07:58:30", "CHECK-IN", 0, "ĐÚNG GIỜ", 26.4, 61.5));
        attendanceLogs.add(createLogEntry("2", "Phạm Minh Tuấn", "08:15:22", "CHECK-IN", 15, "ĐI TRỄ 15P", 26.8, 59.0));
        attendanceLogs.add(createLogEntry("4", "Vũ Đức Nam", "08:05:40", "CHECK-IN", 5, "ĐI TRỄ 5P", 26.9, 58.5));
    }

    private static Map<String, Object> createLogEntry(String code, String name, String timeStr, 
                                                      String type, int late, String status, double temp, double hum) {
        Map<String, Object> log = new HashMap<>();
        log.put("id", UUID.randomUUID().toString().substring(0, 8));
        log.put("employeeCode", code);
        log.put("hoTen", name);
        log.put("timestamp", timeStr + " " + LocalDateTime.now().format(DateTimeFormatter.ofPattern("dd/MM/yyyy")));
        log.put("type", type);
        log.put("lateMinutes", late);
        log.put("status", status);
        log.put("temperature", temp);
        log.put("humidity", hum);
        log.put("deviceId", "WOKWI_STATION_01");
        return log;
    }

    public static class AttendanceRequest {
        public String employeeCode;
        public String deviceId;
        public Double temperature;
        public Double humidity;
    }

    public static class HeartbeatRequest {
        public String deviceId;
        public Double temperature;
        public Double humidity;
        public String status;
    }

    // 1. API NHẬN CHẤM CÔNG TỪ ESP32 WOKWI HOẶC WEB QUICK CHECK-IN
    @PostMapping("/attendance")
    public ResponseEntity<Map<String, Object>> recordAttendance(
            @RequestHeader(value = "X-API-Key", required = false) String key,
            @RequestBody AttendanceRequest req) {

        String code = req.employeeCode != null ? req.employeeCode.trim() : "1";
        String devId = req.deviceId != null ? req.deviceId : "WOKWI_STATION_01";
        double temp = req.temperature != null ? req.temperature : 26.5;
        double hum = req.humidity != null ? req.humidity : 60.0;

        LocalTime now = LocalTime.now();
        String timeDisplay = now.format(DateTimeFormatter.ofPattern("HH:mm:ss"));
        String employeeName = resolveEmployeeName(code);

        // Tính toán lượt quét: Check-in hay Check-out
        String type = now.isBefore(LocalTime.of(12, 0)) ? "CHECK-IN" : "CHECK-OUT";
        int lateMinutes = 0;
        String statusText;

        if ("CHECK-IN".equals(type)) {
            if (now.isAfter(WORK_START_TIME)) {
                lateMinutes = (int) java.time.Duration.between(WORK_START_TIME, now).toMinutes();
                statusText = "ĐI TRỄ " + lateMinutes + " PHÚT";
            } else {
                statusText = "CHECK-IN ĐÚNG GIỜ (100đ)";
            }
        } else {
            if (now.isBefore(WORK_END_TIME)) {
                int early = (int) java.time.Duration.between(now, WORK_END_TIME).toMinutes();
                statusText = "VỀ SỚM " + early + " PHÚT";
            } else {
                statusText = "CHECK-OUT ĐÚNG GIỜ (100đ)";
            }
        }

        // Tạo bản ghi log mới và đưa lên đầu danh sách
        Map<String, Object> newLog = new HashMap<>();
        newLog.put("id", UUID.randomUUID().toString().substring(0, 8));
        newLog.put("employeeCode", code);
        newLog.put("hoTen", employeeName);
        newLog.put("timestamp", timeDisplay + " " + LocalDateTime.now().format(DateTimeFormatter.ofPattern("dd/MM/yyyy")));
        newLog.put("type", type);
        newLog.put("lateMinutes", lateMinutes);
        newLog.put("status", statusText);
        newLog.put("temperature", temp);
        newLog.put("humidity", hum);
        newLog.put("deviceId", devId);

        attendanceLogs.add(0, newLog);
        if (attendanceLogs.size() > 50) {
            attendanceLogs.remove(attendanceLogs.size() - 1);
        }

        // Cập nhật nhịp tim thiết bị
        updateDeviceStatus(devId, temp, hum);

        Map<String, Object> response = new HashMap<>();
        response.put("success", true);
        response.put("employeeCode", code);
        response.put("hoTen", employeeName);
        response.put("status", statusText);
        response.put("lateMinutes", lateMinutes);
        response.put("time", timeDisplay);
        response.put("message", "Ghi nhận chấm công thành công vào CSDL!");
        return ResponseEntity.ok(response);
    }

    // 2. API HEARTBEAT TỪ ESP32 WOKWI
    @PostMapping("/heartbeat")
    public ResponseEntity<Map<String, Object>> heartbeat(
            @RequestHeader(value = "X-API-Key", required = false) String key,
            @RequestBody HeartbeatRequest req) {

        String devId = req.deviceId != null ? req.deviceId : "WOKWI_STATION_01";
        double temp = req.temperature != null ? req.temperature : 26.5;
        double hum = req.humidity != null ? req.humidity : 60.0;

        updateDeviceStatus(devId, temp, hum);

        Map<String, Object> res = new HashMap<>();
        res.put("status", "ACK");
        res.put("serverTime", LocalDateTime.now().toString());
        return ResponseEntity.ok(res);
    }

    // 3. API LẤY DANH SÁCH NHẬT KÝ CHẤM CÔNG (LIVE LOGS)
    @GetMapping("/logs")
    public ResponseEntity<List<Map<String, Object>>> getAttendanceLogs() {
        return ResponseEntity.ok(attendanceLogs);
    }

    // 4. API LẤY DANH SÁCH THIẾT BỊ IOT
    @GetMapping("/devices")
    public ResponseEntity<Collection<Map<String, Object>>> getDevices() {
        return ResponseEntity.ok(deviceRegistry.values());
    }

    // 5. API ĐỒNG BỘ ĐIỂM CHUYÊN CẦN / KỶ LUẬT SANG PHÂN HỆ KPI (DSS Engine Sync)
    @GetMapping("/kpi-sync/{idNhanVien}")
    public ResponseEntity<Map<String, Object>> syncKpiAttendance(@PathVariable String idNhanVien) {
        // Tính toán dựa trên lịch sử chấm công:
        // Đi làm đầy đủ không trễ: 100 điểm
        // Mỗi lần đi trễ trừ 5 điểm
        int totalLateTimes = 0;
        int totalLateMinutes = 0;

        for (Map<String, Object> log : attendanceLogs) {
            String code = String.valueOf(log.get("employeeCode"));
            if (code.equals(idNhanVien) || code.endsWith(idNhanVien)) {
                int late = (int) log.getOrDefault("lateMinutes", 0);
                if (late > 0) {
                    totalLateTimes++;
                    totalLateMinutes += late;
                }
            }
        }

        double calculatedScore = Math.max(50.0, 100.0 - (totalLateTimes * 5.0));

        Map<String, Object> res = new HashMap<>();
        res.put("idNhanVien", idNhanVien);
        res.put("tieuChiKpi", "Kỷ luật & Chuyên cần (Khóa tự động từ IoT)");
        res.put("tiLeChuyenCan", calculatedScore);
        res.put("soLanDiTre", totalLateTimes);
        res.put("tongSoPhutTre", totalLateMinutes);
        res.put("readOnly", true);
        res.put("dssRule", "Tự động khóa và quy đổi từ trạm chấm công IoT Wokwi; loại bỏ cảm tính và gian lận");
        return ResponseEntity.ok(res);
    }

    private void updateDeviceStatus(String devId, double temp, double hum) {
        Map<String, Object> dev = deviceRegistry.computeIfAbsent(devId, k -> new HashMap<>());
        dev.put("deviceId", devId);
        dev.put("deviceName", "Trạm Chấm Công Cổng Chính (Wokwi ESP32)");
        dev.put("location", "Cổng Chính - Tầng 1");
        dev.put("status", "ONLINE");
        dev.put("lastHeartbeat", LocalDateTime.now().format(DateTimeFormatter.ofPattern("HH:mm:ss dd/MM/yyyy")));
        dev.put("temperature", Math.round(temp * 10.0) / 10.0);
        dev.put("humidity", Math.round(hum * 10.0) / 10.0);
    }

    private String resolveEmployeeName(String code) {
        Map<String, String> nameMap = new HashMap<>();
        nameMap.put("1", "Hoàng Văn Thắng");
        nameMap.put("101", "Hoàng Văn Thắng");
        nameMap.put("nv01", "Hoàng Văn Thắng");
        nameMap.put("2", "Phạm Minh Tuấn");
        nameMap.put("102", "Phạm Minh Tuấn");
        nameMap.put("nv02", "Phạm Minh Tuấn");
        nameMap.put("3", "Đỗ Thu Hà");
        nameMap.put("103", "Đỗ Thu Hà");
        nameMap.put("nv03", "Đỗ Thu Hà");
        nameMap.put("4", "Vũ Đức Nam");
        nameMap.put("104", "Vũ Đức Nam");
        return nameMap.getOrDefault(code.toLowerCase(), "Nhân viên Mã #" + code);
    }
}
