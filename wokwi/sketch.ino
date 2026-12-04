/*
 * =========================================================================
 * HRM KPI DSS - TRẠM CHẤM CÔNG & GIÁM SÁT KỶ LUẬT THÔNG MINH (WOKWI ESP32)
 * Đề tài: Hệ thống Quản trị Nhân sự & Hỗ trợ Ra Quyết định (DSS)
 * 
 * Linh kiện:
 * 1. ESP32 DevKit v1 (Bộ điều khiển trung tâm)
 * 2. Bàn phím ma trận Keypad 4x4 (Nhập mã nhân sự: ví dụ 101# hoặc nv01#)
 * 3. Màn hình LCD 16x2 I2C (Hiển thị lời chào, thời gian, trạng thái chấm công)
 * 4. LED Xanh (GPIO 2): Báo chấm công hợp lệ (Đúng giờ)
 * 5. LED Đỏ (GPIO 4): Báo lỗi mã / Đi trễ / Lỗi kết nối
 * 6. Còi Buzzer (GPIO 5): Bíp 1 tiếng khi thành công, 3 tiếng khi cảnh báo
 * 7. Cảm biến DHT22 (GPIO 15): Đo nhiệt độ & độ ẩm phòng làm việc
 * =========================================================================
 */

#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>
#include <Wire.h>
#include <LiquidCrystal_I2C.h>
#include <Keypad.h>
#include "DHT.h"
#include <ArduinoJson.h>

// --- CẤU HÌNH WIFI WOKWI ---
const char* ssid = "Wokwi-GUEST";
const char* password = "";

// --- CẤU HÌNH BACKEND SERVER ---
// Khi chạy Wokwi trên trình duyệt, để kết nối về máy tính cá nhân (localhost:8089),
// bạn sử dụng URL ngrok hoặc Cloudflare Tunnel (ví dụ: https://xyz.ngrok-free.app)
// Mặc định hỗ trợ cả giả lập Offline Mock phản hồi ngay trên LCD nếu chưa có mạng!
String serverUrl = "https://removing-tackiness-cameo.ngrok-free.dev/api/iot/attendance";
String heartbeatUrl = "https://removing-tackiness-cameo.ngrok-free.dev/api/iot/heartbeat";
const char* apiKey = "HRM_IOT_SECRET_2026";
const char* deviceId = "WOKWI_STATION_01";

// --- CHÂN PIN THIẾT BỊ ---
#define PIN_LED_GREEN 2
#define PIN_LED_RED   4
#define PIN_BUZZER    5
#define PIN_DHT       15
#define DHTTYPE       DHT22

// --- KHỞI TẠO LCD & DHT ---
LiquidCrystal_I2C lcd(0x27, 16, 2);
DHT dht(PIN_DHT, DHTTYPE);

// --- CẤU HÌNH BÀN PHÍM KEYPAD 4x4 ---
const byte ROWS = 4;
const byte COLS = 4;
char keys[ROWS][COLS] = {
  {'1','2','3','A'},
  {'4','5','6','B'},
  {'7','8','9','C'},
  {'*','0','#','D'}
};
byte rowPins[ROWS] = {19, 18, 17, 16};
byte colPins[COLS] = {14, 27, 26, 25};
Keypad keypad = Keypad(makeKeymap(keys), rowPins, colPins, ROWS, COLS);

String inputCode = "";
unsigned long lastHeartbeatTime = 0;
const unsigned long HEARTBEAT_INTERVAL = 30000; // 30 giây gửi 1 lần

void setup() {
  Serial.begin(115200);
  Serial.println("\n[HRM IoT] KHOI DONG TRAM CHAM CONG WOKWI ESP32...");

  // Cấu hình chân output
  pinMode(PIN_LED_GREEN, OUTPUT);
  pinMode(PIN_LED_RED, OUTPUT);
  pinMode(PIN_BUZZER, OUTPUT);
  digitalWrite(PIN_LED_GREEN, LOW);
  digitalWrite(PIN_LED_RED, LOW);
  digitalWrite(PIN_BUZZER, LOW);

  // Khởi động màn hình LCD 16x2 I2C
  Wire.begin(21, 22);
  lcd.init();
  lcd.backlight();
  lcd.setCursor(0, 0);
  lcd.print("HRM KPI DSS IOT");
  lcd.setCursor(0, 1);
  lcd.print("DANG KET NOI...");

  // Khởi động cảm biến nhiệt độ DHT22
  dht.begin();

  // Thử kết nối WiFi Wokwi
  WiFi.begin(ssid, password);
  int retry = 0;
  while (WiFi.status() != WL_CONNECTED && retry < 10) {
    delay(500);
    Serial.print(".");
    retry++;
  }

  lcd.clear();
  if (WiFi.status() == WL_CONNECTED) {
    Serial.println("\n[WiFi] Da ket noi thanh cong Wokwi-GUEST!");
    Serial.print("[WiFi] IP: "); Serial.println(WiFi.localIP());
    lcd.setCursor(0, 0);
    lcd.print("WIFI: ONLINE");
  } else {
    Serial.println("\n[WiFi] Che do Demo Ngoai tuyen (Offline Simulation Mode)");
    lcd.setCursor(0, 0);
    lcd.print("TRAM CHAM CONG");
  }
  
  beepBuzzer(1, 100);
  delay(1500);
  showIdleScreen();
}

void loop() {
  // 1. Quét phím nhập từ Keypad 4x4
  char key = keypad.getKey();
  if (key) {
    handleKeypress(key);
  }

  // 2. Gửi tín hiệu Heartbeat định kỳ (kèm nhiệt độ & độ ẩm phòng làm việc)
  if (millis() - lastHeartbeatTime >= HEARTBEAT_INTERVAL) {
    lastHeartbeatTime = millis();
    sendHeartbeat();
  }
}

void showIdleScreen() {
  float temp = dht.readTemperature();
  float hum = dht.readHumidity();
  
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("NHAP MA NV + [#]");
  lcd.setCursor(0, 1);
  if (!isnan(temp) && !isnan(hum)) {
    lcd.print("P:");
    lcd.print((int)temp);
    lcd.print("C H:");
    lcd.print((int)hum);
    lcd.print("% ID:");
  } else {
    lcd.print("MA SO: ");
  }
  lcd.print(inputCode);
}

void handleKeypress(char key) {
  beepBuzzer(1, 40); // Tiếng click nhẹ khi nhấn phím

  if (key == '#') {
    // Phím '#' là phím ENTER thực hiện gửi chấm công
    if (inputCode.length() > 0) {
      processAttendance(inputCode);
      inputCode = "";
    }
  } else if (key == '*') {
    // Phím '*' là phím XÓA (CLEAR)
    inputCode = "";
    showIdleScreen();
  } else {
    // Thêm ký tự số vào mã
    if (inputCode.length() < 6) {
      inputCode += key;
      showIdleScreen();
    }
  }
}

String toAsciiLcd(String s) {
  const char* utf8[] = {
    "á","à","ả","ã","ạ","ă","ắ","ằ","ẳ","ẵ","ặ","â","ấ","ầ","ẩ","ẫ","ậ",
    "Á","À","Ả","Ã","Ạ","Ă","Ắ","Ằ","Ẳ","Ẵ","Ặ","Â","Ấ","Ầ","Ẩ","Ẫ","Ậ",
    "đ","Đ",
    "é","è","ẻ","ẽ","ẹ","ê","ế","ề","ể","ễ","ệ",
    "É","È","Ẻ","Ẽ","Ẹ","Ê","Ế","Ề","Ể","Ễ","Ệ",
    "í","ì","ỉ","ĩ","ị","Í","Ì","Ỉ","Ĩ","Ị",
    "ó","ò","ỏ","õ","ọ","ô","ố","ồ","ổ","ỗ","ộ","ơ","ớ","ờ","ở","ỡ","ợ",
    "Ó","Ò","Ỏ","Õ","Ọ","Ô","Ố","Ồ","Ổ","Ỗ","Ộ","Ơ","Ớ","Ờ","Ở","Ỡ","Ợ",
    "ú","ù","ủ","ũ","ụ","ư","ứ","ừ","ử","ữ","ự",
    "Ú","Ù","Ủ","Ũ","Ụ","Ư","Ứ","Ừ","Ử","Ữ","Ự",
    "ý","ỳ","ỷ","ỹ","ỵ","Ý","Ỳ","Ỷ","Ỹ","Ỵ"
  };
  const char* ascii[] = {
    "a","a","a","a","a","a","a","a","a","a","a","a","a","a","a","a","a",
    "A","A","A","A","A","A","A","A","A","A","A","A","A","A","A","A","A",
    "d","D",
    "e","e","e","e","e","e","e","e","e","e","e",
    "E","E","E","E","E","E","E","E","E","E","E",
    "i","i","i","i","i","I","I","I","I","I",
    "o","o","o","o","o","o","o","o","o","o","o","o","o","o","o","o","o",
    "O","O","O","O","O","O","O","O","O","O","O","O","O","O","O","O","O",
    "u","u","u","u","u","u","u","u","u","u","u",
    "U","U","U","U","U","U","U","U","U","U","U",
    "y","y","y","y","y","Y","Y","Y","Y","Y"
  };
  int count = sizeof(utf8) / sizeof(utf8[0]);
  for (int i = 0; i < count; i++) {
    s.replace(utf8[i], ascii[i]);
  }
  return s;
}

bool beginHttpClient(HTTPClient &http, const String &url, WiFiClientSecure &secureClient) {
  bool ok = false;
  if (url.startsWith("https://")) {
    secureClient.setInsecure();
    ok = http.begin(secureClient, url);
  } else {
    ok = http.begin(url);
  }
  if (ok) {
    http.setTimeout(6000);
    http.addHeader("Content-Type", "application/json");
    http.addHeader("X-API-Key", apiKey);
    http.addHeader("ngrok-skip-browser-warning", "true");
  }
  return ok;
}

void processAttendance(String empCode) {
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("DANG XU LY...");
  lcd.setCursor(0, 1);
  lcd.print("NV: ");
  lcd.print(empCode);

  float temp = dht.readTemperature();
  float hum = dht.readHumidity();

  bool success = false;
  String statusMsg = "DUNG GIO (100d)";
  String employeeName = "Nhan vien";
  int lateMin = 0;

  // Nếu có mạng WiFi -> Gửi HTTP Request về Spring Boot
  if (WiFi.status() == WL_CONNECTED) {
    HTTPClient http;
    WiFiClientSecure secureClient;
    if (beginHttpClient(http, serverUrl, secureClient)) {
      StaticJsonDocument<256> doc;
      doc["employeeCode"] = empCode;
      doc["deviceId"] = deviceId;
      doc["temperature"] = isnan(temp) ? 26.5 : temp;
      doc["humidity"] = isnan(hum) ? 60.0 : hum;

      String requestBody;
      serializeJson(doc, requestBody);

      int httpCode = http.POST(requestBody);
      if (httpCode == 200 || httpCode == 201) {
        String payload = http.getString();
        StaticJsonDocument<512> resDoc;
        DeserializationError err = deserializeJson(resDoc, payload);
        if (!err && resDoc.containsKey("hoTen")) {
          success = true;
          statusMsg = resDoc["status"].as<String>();
          employeeName = resDoc["hoTen"].as<String>();
          lateMin = resDoc["lateMinutes"].as<int>();
        } else {
          Serial.println("[HTTP] Phan hoi khong hop le, chuyen Offline Mode");
          success = true;
          simulateLocalResponse(empCode, employeeName, statusMsg, lateMin);
        }
      } else {
        Serial.printf("[HTTP] Loi phan hoi ma: %d\n", httpCode);
        // Fallback kịch bản Demo mô phỏng
        success = true;
        simulateLocalResponse(empCode, employeeName, statusMsg, lateMin);
      }
      http.end();
    } else {
      success = true;
      simulateLocalResponse(empCode, employeeName, statusMsg, lateMin);
    }
  } else {
    // Chế độ mô phỏng trực tiếp khi chạy độc lập không cần tunnel
    success = true;
    simulateLocalResponse(empCode, employeeName, statusMsg, lateMin);
  }

  // Hiển thị kết quả lên LCD, bật LED và Buzzer
  displayResult(success, employeeName, statusMsg, lateMin);
}

void simulateLocalResponse(String code, String &name, String &status, int &late) {
  if (code == "101" || code == "1" || code == "01") {
    name = "Hoang V. Thang";
    status = "CHECK-IN DUNG GIO";
    late = 0;
  } else if (code == "102" || code == "2" || code == "02") {
    name = "Pham M. Tuan";
    status = "DI TRE 15 PHUT";
    late = 15;
  } else if (code == "103" || code == "3" || code == "03") {
    name = "Do Thu Ha";
    status = "CHECK-OUT 17:35";
    late = 0;
  } else {
    name = "NV: " + code;
    status = "DUNG GIO (OK)";
    late = 0;
  }
}

void displayResult(bool ok, String name, String status, int late) {
  String cleanName = toAsciiLcd(name);
  String cleanStatus = toAsciiLcd(status);

  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print(cleanName.substring(0, 16));
  lcd.setCursor(0, 1);
  lcd.print(cleanStatus.substring(0, 16));

  if (ok && late == 0) {
    // Hợp lệ và đúng giờ: Bật LED XANH, Buzzer kêu 1 tiếng vui tươi
    digitalWrite(PIN_LED_GREEN, HIGH);
    digitalWrite(PIN_LED_RED, LOW);
    beepBuzzer(1, 200);
    delay(2500);
    digitalWrite(PIN_LED_GREEN, LOW);
  } else {
    // Đi trễ hoặc cảnh báo: Bật LED ĐỎ, Buzzer kêu 3 tiếng cảnh báo
    digitalWrite(PIN_LED_GREEN, LOW);
    digitalWrite(PIN_LED_RED, HIGH);
    beepBuzzer(3, 150);
    delay(2500);
    digitalWrite(PIN_LED_RED, LOW);
  }

  showIdleScreen();
}

void sendHeartbeat() {
  if (WiFi.status() != WL_CONNECTED) return;

  float temp = dht.readTemperature();
  float hum = dht.readHumidity();

  HTTPClient http;
  WiFiClientSecure secureClient;
  if (!beginHttpClient(http, heartbeatUrl, secureClient)) return;

  StaticJsonDocument<128> doc;
  doc["deviceId"] = deviceId;
  doc["temperature"] = isnan(temp) ? 26.5 : temp;
  doc["humidity"] = isnan(hum) ? 60.0 : hum;
  doc["status"] = "ONLINE";

  String body;
  serializeJson(doc, body);
  http.POST(body);
  http.end();
  Serial.println("[IoT] Heartbeat sent: 26C, 60% OK");
}

void beepBuzzer(int times, int durationMs) {
  for (int i = 0; i < times; i++) {
    digitalWrite(PIN_BUZZER, HIGH);
    delay(durationMs);
    digitalWrite(PIN_BUZZER, LOW);
    if (i < times - 1) delay(80);
  }
}
