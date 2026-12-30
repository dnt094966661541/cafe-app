# Tài liệu mô tả — Cà Phê App

## 1. Giới thiệu
**Cà Phê App** là ứng dụng đặt cà phê và quản lý quán, gồm ứng dụng di động **Flutter** và máy chủ **ASP.NET Core Web API** kết nối **SQL Server LocalDB**.

- **Đối tượng sử dụng**: Khách hàng và Chủ quán.
- **Công nghệ**:
  - Mobile: Flutter (Dart), `provider`, `http`, `shared_preferences`, `firebase_core`, `firebase_messaging`.
  - Backend: ASP.NET Core Minimal API (.NET 10), Entity Framework Core, JWT Bearer, PBKDF2.
  - Database: SQLite (`server/CafeApp.Api/CafeAppDb.db`) — có thể chuyển sang SQL Server trong `appsettings.json`.
  - Thanh toán: Tiền mặt tại bàn / khi nhận và chuyển khoản **VietQR**.

## 2. Cấu trúc thư mục
```text
CafeApp_Project/
  flutter/                 Ứng dụng Flutter (Android / Web / Windows)
    lib/
      models/              Mô hình dữ liệu (Product, Order, Coupon, Voucher...)
      providers/           Quản lý trạng thái (Auth, Cart, Menu, Order...)
      screens/             Các màn hình khách hàng & chủ quán
      services/            Gọi API (ApiClient), thông báo đẩy (PushService)
      widgets/             Thành phần dùng chung (hộp thoại QR, form món...)
  server/CafeApp.Api/      Máy chủ ASP.NET Core Web API
    Data/                  Entities, AppDbContext, Seed dữ liệu mẫu
    Endpoints/             Auth, Menu, Orders, UserData, Admin
    Services/              JWT, băm mật khẩu, tự xử lý đơn, Push FCM
  docs/                    Tài liệu mô tả, database, hướng dẫn Firebase
```

## 3. Chức năng chính

### Khách hàng
- Đăng ký, đăng nhập (lưu phiên bằng JWT), **Quên mật khẩu** (mã OTP 6 số, hiệu lực 5 phút).
- Xem thực đơn theo nhóm, tìm kiếm không dấu, sắp xếp (gồm bán chạy), yêu thích.
- Chọn size (`S/M/L`), ghi chú món, quản lý giỏ hàng.
- Áp mã giảm giá / voucher đổi điểm.
- Chọn hình thức nhận món (**Tại quán**, **Mang đi**, **Giao hàng**) và hẹn giờ.
- Chọn thanh toán **Tiền mặt tại bàn / khi nhận** hoặc **Chuyển khoản QR (VietQR)**.
- Theo dõi trạng thái đơn, xem mã QR, hủy đơn (khi chờ xác nhận), đánh giá, đặt lại.
- Tích điểm (10.000đ = 1 điểm), hạng thành viên (**Đồng / Bạc / Vàng**), đổi điểm lấy voucher.
- Nhận thông báo đơn hàng, đổi họ tên và mật khẩu.

### Chủ quán
- Quản lý đơn hàng: nhận đơn, hoàn thành, từ chối/hủy kèm lý do.
- Xem phương thức thanh toán và **xác nhận đã thu tiền / đã nhận chuyển khoản QR**.
- Quản lý thực đơn: thêm, sửa món, bật/tắt hết hàng.
- Quản lý mã giảm giá: tạo mới, bật/tắt mã.
- **Thống kê**: doanh thu, số đơn hoàn thành, giá trị TB, biểu đồ 7 ngày, món bán chạy, doanh thu theo nhóm, khung giờ đông khách, đánh giá khách hàng (có phản hồi).
- Bật/tắt chế độ **Tự động xử lý đơn**.

## 4. Cơ sở dữ liệu (các bảng chính)
- `Users`: tài khoản khách & chủ quán (`Phone`, `FullName`, `PasswordHash`, `Role`).
- `Categories`, `Products`: nhóm món và thực đơn.
- `Orders`, `OrderItems`: đơn hàng, chi tiết món, `PaymentMethod`, `PaymentStatus`, `Rating`, `OwnerReply`.
- `Coupons`, `Vouchers`: mã khuyến mãi và voucher đổi điểm.
- `Notifications`, `Favorites`, `DeviceTokens`: thông báo, món yêu thích, FCM token.

## 5. API chính
| Nhóm | Endpoint tiêu biểu |
|---|---|
| Xác thực | `POST /api/auth/register`, `/login`, `/forgot-password`, `/reset-password`, `/change-password`, `PUT /api/auth/profile` |
| Thực đơn | `GET /api/menu` |
| Đơn hàng (khách) | `GET/POST /api/orders`, `POST /api/orders/{id}/cancel`, `/review` |
| Cá nhân | `/api/favorites`, `/api/rewards`, `/api/notifications`, `/api/devices` |
| Quản trị (chủ quán) | `/api/admin/orders`, `PUT /orders/{id}/status`, `PUT /orders/{id}/payment`, `PUT /orders/{id}/reply`, `/products`, `/coupons`, `/settings` |

## 6. Hướng dẫn chạy nhanh
1. **Server**:
   ```powershell
   cd CafeApp_Project\server\CafeApp.Api
   dotnet run --urls "http://0.0.0.0:5080"
   ```
   *(Lần đầu tự tạo `CafeAppDb` và nạp dữ liệu mẫu.)*
2. **Flutter**:
   ```powershell
   cd CafeApp_Project\flutter
   flutter run
   ```
   *(Emulator tự nối `http://10.0.2.2:5080`. Hoặc mở thư mục `flutter` trong Android Studio rồi nhấn Run.)*

## 7. Tài khoản mẫu
- **Khách hàng**: `0901234567` / `123456` (thêm `0911111111`, `0922222222` cùng mật khẩu)
- **Chủ quán**: `0900000000` / `admin123`
