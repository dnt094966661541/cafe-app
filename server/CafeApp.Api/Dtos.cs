namespace CafeApp.Api;

// ===== Tài khoản =====
public record RegisterRequest(string? FullName, string? Phone, string? Password);
public record LoginRequest(string? Phone, string? Password);
public record UpdateProfileRequest(string? FullName);
public record ChangePasswordRequest(string? OldPassword, string? NewPassword);
public record ForgotPasswordRequest(string? Phone);
public record ResetPasswordRequest(string? Phone, string? Code, string? NewPassword);
public record AuthResponse(string Token, string Phone, string FullName, string Role);

// ===== Thực đơn =====
public record CategoryDto(int Id, string Name);
public record ProductDto(int Id, int CategoryId, string Name, string Description, int Price, string Icon, bool Available, int Sold);
public record MenuDto(List<CategoryDto> Categories, List<ProductDto> Products);
public record ProductRequest(int CategoryId, string? Name, string? Description, int Price);
public record AvailabilityRequest(bool Available);

// ===== Mã giảm giá =====
public record CouponDto(string Code, string Description, int MinSubtotal, int Percent, int Amount, int MaxDiscount, bool Active);
public record CreateCouponRequest(string? Code, bool IsPercent, int Value, int MinSubtotal, int MaxDiscount);
public record ActiveRequest(bool Active);

// ===== Đơn hàng =====
public record OrderItemRequest(int ProductId, string? Size, string? Note, int Quantity);
public record FulfillmentRequest(string? Type, string? TableNo, string? Address);
public record PlaceOrderRequest(
    List<OrderItemRequest>? Items,
    string? Note,
    string? CouponCode,
    int? VoucherId,
    FulfillmentRequest? Fulfillment,
    int? PickupMinutes,
    string? PaymentMethod);

public record FulfillmentDto(string Type, string TableNo, string Address);
public record OrderItemDto(int ProductId, string ProductName, int CategoryId, string Icon, int BasePrice, string? Size, string Note, int Quantity);
public record OrderDto(
    int Id,
    string CustomerPhone,
    DateTime CreatedAt,
    int Total,
    int Discount,
    int ShippingFee,
    string Status,
    string Summary,
    FulfillmentDto Fulfillment,
    string Note,
    int Rating,
    string Review,
    List<OrderItemDto> Items,
    DateTime? PickupAt,
    string CancelReason,
    string OwnerReply,
    string PaymentMethod,
    string PaymentStatus);

public record StatusRequest(string? Status, string? Reason);
public record PaymentStatusRequest(bool Paid);
public record ReplyRequest(string? Text);
public record ReviewRequest(int Stars, string? Text);
public record SettingsDto(bool AutoProcess);

// ===== Điểm thưởng, thông báo, yêu thích =====
public record VoucherDto(int Id, int Amount, bool Used);
public record RewardsDto(int SpentPoints, List<VoucherDto> Vouchers);
public record RedeemRequest(int Points);
public record NoticeDto(int Id, string Message, DateTime CreatedAt, bool Read);
public record FavoriteDto(bool Favorite);
public record DeviceRequest(string? Token);
