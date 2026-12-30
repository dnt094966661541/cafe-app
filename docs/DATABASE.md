# Cơ sở dữ liệu CafeAppDb

Mặc định dùng SQLite và được tạo tự động khi server chạy lần đầu (`EnsureCreated`), sau đó nạp dữ liệu mẫu (`Seed`). Có thể cấu hình SQL Server trong `appsettings.json`.
Tiền lưu bằng số nguyên (đồng). Thời gian lưu theo giờ UTC.

| Bảng | Cột chính | Ghi chú |
|---|---|---|
| **Users** | Id (PK), Phone (duy nhất), FullName, PasswordHash, Role (Customer/Owner), PointsSpent, CreatedAt | Mật khẩu băm PBKDF2-SHA256 + salt |
| **Categories** | Id (PK), Name | Cà phê, Trà, Sinh tố, Bánh |
| **Products** | Id (PK), CategoryId (FK→Categories), Name, Description, Price, Icon, Available | Available = false là hết hàng |
| **Coupons** | Id (PK), Code (duy nhất), Description, MinSubtotal, Percent, Amount, MaxDiscount, Active | Giảm % hoặc giảm tiền |
| **Orders** | Id (PK), UserId (FK→Users), CreatedAt, UpdatedAt, Total, Discount, ShippingFee, Status, Summary, FulfillmentType, TableNo, Address, Note, Rating, Review, VoucherId | Status: Chờ xác nhận, Đang pha chế, Hoàn thành, Đã hủy |
| **OrderItems** | Id (PK), OrderId (FK→Orders), ProductId, ProductName, CategoryId, Icon, BasePrice, Size, Note, Quantity | Lưu bản sao tên/giá lúc đặt nên đổi giá sau này không làm sai đơn cũ |
| **Vouchers** | Id (PK), UserId, Amount, Used, CreatedAt | Voucher đổi từ điểm |
| **Notifications** | Id (PK), UserId, Message, CreatedAt, IsRead | Thông báo theo từng người |
| **Favorites** | (UserId, ProductId) khóa chính kép | Món yêu thích |

## Quan hệ
- Users 1 — n Orders; Orders 1 — n OrderItems.
- Categories 1 — n Products.
- Users 1 — n Vouchers, Notifications, Favorites (liên kết bằng UserId).

## Quy tắc quan trọng
- Server **tự tính lại** mọi khoản tiền từ giá trong bảng Products, không tin số liệu do ứng dụng gửi.
- Điểm tích lũy = tổng (Total / 10.000) của các đơn Hoàn thành; điểm đã đổi lưu ở Users.PointsSpent.
- Hủy đơn thì voucher đã dùng (Orders.VoucherId) được hoàn lại.

