/// Địa chỉ máy chủ API (CafeApp.Api).
///
/// - Android Emulator: 10.0.2.2 chính là máy tính đang chạy server.
/// - Điện thoại thật (cùng mạng Wi-Fi với máy tính): dùng IP của máy tính, ví dụ
///   flutter run --dart-define=API_URL=http://192.168.1.10:5080
const String kApiBaseUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://10.0.2.2:5080',
);

/// Thông tin tài khoản ngân hàng hiển thị mã VietQR khi khách chọn "Chuyển khoản QR".
/// Bạn có thể đổi sang số tài khoản thật của quán.
const String kBankId = 'MB';
const String kBankName = 'MB Bank';
const String kBankAccountNo = '0900000000';
const String kBankAccountName = 'CAFE APP DEMO';
