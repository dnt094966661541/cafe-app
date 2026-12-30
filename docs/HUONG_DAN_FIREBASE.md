# Hướng dẫn Firebase cho CafeApp

CafeApp dùng Firebase để gửi thông báo đẩy trên Android. Đăng nhập, thực đơn và đơn hàng vẫn đi qua CafeApp API.

## 1. Cấu hình app Android

1. Trong Firebase Console, mở project CafeApp và đăng ký Android app với package name `com.nhom.cafe_app`.
2. Tải `google-services.json` và đặt tại `flutter/android/app/google-services.json`.
3. Source đã có Firebase dependencies, Google Services Gradle plugin và khai báo `firebase_messaging_installation_id_enabled` trong AndroidManifest. Không cần thêm các dòng đó lần nữa.

## 2. Cấu hình server gửi thông báo

1. Firebase Console → Project settings → Service accounts → Firebase Admin SDK → **Generate new private key**.
2. Đặt file vừa tải cạnh `Program.cs`, với tên chính xác:
   `server/CafeApp.Api/firebase-service-account.json`
3. File khóa đã bị Git ignore. Không gửi file này lên chat hoặc commit lên GitHub.
4. Từ thư mục `server/CafeApp.Api`, chạy:
   ```powershell
   dotnet run --urls "http://0.0.0.0:5080"
   ```
   Cấu hình mặc định dùng SQLite tại `CafeAppDb.db`. Khi server đã khởi động với cấu hình Firebase, log sẽ có `Đã bật thông báo đẩy Firebase.`

## 3. Chạy và kiểm tra

1. Mở Android Emulator có Google Play Services.
2. Từ thư mục `flutter`, chạy `flutter pub get`, rồi `flutter run` và chọn emulator.
3. Đăng nhập, cho phép thông báo khi Android hỏi. Đặt đơn khách hàng rồi đưa app xuống nền. Khi server cập nhật trạng thái đơn, emulator sẽ hiện thông báo.

## Cách hoạt động

App đăng ký Firebase Installation ID sau khi đăng nhập và gửi ID lên `POST /api/devices`. Server lưu ID theo tài khoản. Khi có thông báo mới, server dùng Firebase Admin gửi tới ID đó. Khi đăng xuất, app yêu cầu server gỡ ID khỏi tài khoản hiện tại.

## Lỗi thường gặp

| Hiện tượng | Cách xử lý |
|---|---|
| Build báo thiếu `google-services.json` | Đặt đúng file tại `flutter/android/app/google-services.json` và kiểm tra package name là `com.nhom.cafe_app`. |
| Log server báo chưa có file khóa Firebase | Đặt `firebase-service-account.json` cạnh `Program.cs`; không dùng `google-services.json` thay thế. |
| App không đăng ký thiết bị | Dùng Android Emulator có Google Play Services và cấp quyền thông báo. |
| API không kết nối được | Chạy server ở cổng 5080; Android Emulator dùng `http://10.0.2.2:5080`. |