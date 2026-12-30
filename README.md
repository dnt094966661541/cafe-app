# CafeApp

CafeApp là ứng dụng đặt món và quản lý quán cà phê, gồm ứng dụng Flutter cho Android và REST API viết bằng ASP.NET Core .NET 10. Khách hàng đặt món và theo dõi đơn; chủ quán xử lý đơn, quản lý thực đơn, ưu đãi và xem thống kê.

## Chức năng

**Khách hàng:** đăng ký/đăng nhập, xem và tìm thực đơn, chọn size và ghi chú, lưu giỏ theo tài khoản, sử dụng coupon hoặc voucher, chọn tại quán/mang đi/giao hàng, theo dõi đơn, đánh giá, tích điểm và nhận thông báo.

**Chủ quán:** xử lý hoặc hủy đơn, xác nhận thanh toán, quản lý món và coupon, phản hồi đánh giá, xem doanh thu và các thống kê hoạt động.

## Công nghệ và cấu trúc

```text
android/                 Android app Flutter
lib/                     Giao diện, provider, model và service
server/CafeApp.Api/      ASP.NET Core REST API
  Data/                  Entity Framework Core và dữ liệu mẫu
  Endpoints/             API xác thực, menu, đơn hàng và quản trị
  Services/              JWT, băm mật khẩu, xử lý đơn, Firebase push
docs/                    Mô tả, database, Firebase và slide
```

- Mobile: Flutter/Dart, Provider, Dio, Shared Preferences, Firebase Messaging.
- Server: ASP.NET Core .NET 10, Entity Framework Core, JWT Bearer.
- Database mặc định: SQLite, tạo tự động tại `server/CafeApp.Api/CafeAppDb.db`.

## Chạy server

Cần .NET 10 SDK. Mở PowerShell tại thư mục repo:

```powershell
cd server/CafeApp.Api
dotnet restore
dotnet run --urls "http://0.0.0.0:5080"
```

Server tự tạo database và dữ liệu mẫu ở lần chạy đầu. Kiểm tra bằng `http://localhost:5080/` hoặc `http://localhost:5080/api/menu`.

## Chạy ứng dụng Flutter

Cần Flutter SDK và Android Emulator. Mở terminal mới tại thư mục repo:

```powershell
flutter pub get
flutter run
```

Emulator Android gọi server tại `http://10.0.2.2:5080`. Nếu dùng điện thoại thật, đặt API URL bằng địa chỉ IP máy chạy server:

```powershell
flutter run --dart-define=API_URL=http://<IP-may-tinh>:5080
```

### Firebase

Để build ứng dụng Android có Firebase, tải cấu hình Android của project Firebase và đặt tại `android/app/google-services.json`. Để gửi push từ server, đặt khóa Firebase Admin cạnh `Program.cs` với tên `firebase-service-account.json`. Hai file cấu hình đều nằm trong `.gitignore`; không commit chúng lên GitHub. Hướng dẫn chi tiết ở [docs/HUONG_DAN_FIREBASE.md](docs/HUONG_DAN_FIREBASE.md).

App vẫn dùng được nếu chưa cấu hình Firebase push. OTP đặt lại mật khẩu trong bản demo không gửi SMS thật. VietQR hiển thị thông tin chuyển khoản; chủ quán xác nhận thanh toán thủ công, chưa có đối soát ngân hàng tự động.

## Tài liệu

- [Tài liệu mô tả](docs/TAI_LIEU_MO_TA.md)
- [Cấu trúc database](docs/DATABASE.md)
- [Hướng dẫn Firebase](docs/HUONG_DAN_FIREBASE.md)

- [Slide thuyết trình](docs/CAFEAPP_BAI_THUYET_TRINH.pptx)

## Tài khoản mẫu

- Khách hàng: `0901234567` / `123456`
- Chủ quán: `0900000000` / `admin123`

Đây là tài khoản demo được nạp bởi mã nguồn; không sử dụng thông tin này cho môi trường thật.
