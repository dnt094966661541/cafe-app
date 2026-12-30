namespace CafeApp.Api.Data;

public static class Roles
{
    public const string Customer = "Customer";
    public const string Owner = "Owner";
}

public static class OrderStatus
{
    public const string Pending = "Chờ xác nhận";
    public const string Preparing = "Đang pha chế";
    public const string Completed = "Hoàn thành";
    public const string Cancelled = "Đã hủy";
}

public static class FulfillmentTypes
{
    public const string DineIn = "dineIn";
    public const string Takeaway = "takeaway";
    public const string Delivery = "delivery";

    public static bool IsValid(string? t) =>
        t == DineIn || t == Takeaway || t == Delivery;
}

public static class PaymentMethods
{
    public const string Cash = "cash";
    public const string Qr = "qr";

    public static bool IsValid(string? m) => m == Cash || m == Qr;
}

public static class PaymentStatuses
{
    public const string Unpaid = "Chưa thanh toán";
    public const string Paid = "Đã thanh toán";
}

public class User
{
    public int Id { get; set; }
    public string Phone { get; set; } = "";
    public string FullName { get; set; } = "";
    public string PasswordHash { get; set; } = "";
    public string Role { get; set; } = Roles.Customer;
    public int PointsSpent { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}

public class Category
{
    public int Id { get; set; }
    public string Name { get; set; } = "";
}

public class Product
{
    public int Id { get; set; }
    public int CategoryId { get; set; }
    public Category? Category { get; set; }
    public string Name { get; set; } = "";
    public string Description { get; set; } = "";
    public int Price { get; set; }
    public string Icon { get; set; } = "";
    public bool Available { get; set; } = true;
}

public class Coupon
{
    public int Id { get; set; }
    public string Code { get; set; } = "";
    public string Description { get; set; } = "";
    public int MinSubtotal { get; set; }
    public int Percent { get; set; }
    public int Amount { get; set; }
    public int MaxDiscount { get; set; }
    public bool Active { get; set; } = true;
}

public class Order
{
    public int Id { get; set; }
    public int UserId { get; set; }
    public User? User { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
    public int Total { get; set; }
    public int Discount { get; set; }
    public int ShippingFee { get; set; }
    public string Status { get; set; } = OrderStatus.Pending;
    public string Summary { get; set; } = "";
    public string FulfillmentType { get; set; } = FulfillmentTypes.DineIn;
    public string TableNo { get; set; } = "";
    public string Address { get; set; } = "";
    public string Note { get; set; } = "";
    public int Rating { get; set; }
    public string Review { get; set; } = "";
    public int? VoucherId { get; set; }
    public DateTime? PickupAt { get; set; }
    public string CancelReason { get; set; } = "";
    public string OwnerReply { get; set; } = "";
    public string PaymentMethod { get; set; } = PaymentMethods.Cash;
    public string PaymentStatus { get; set; } = PaymentStatuses.Unpaid;
    public List<OrderItem> Items { get; set; } = new();
}

public class OrderItem
{
    public int Id { get; set; }
    public int OrderId { get; set; }
    public int ProductId { get; set; }
    public string ProductName { get; set; } = "";
    public int CategoryId { get; set; }
    public string Icon { get; set; } = "";
    public int BasePrice { get; set; }
    public string? Size { get; set; }
    public string Note { get; set; } = "";
    public int Quantity { get; set; }
}

public class Voucher
{
    public int Id { get; set; }
    public int UserId { get; set; }
    public int Amount { get; set; }
    public bool Used { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}

public class Notification
{
    public int Id { get; set; }
    public int UserId { get; set; }
    public string Message { get; set; } = "";
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public bool IsRead { get; set; }
}

/// <summary>Mã thiết bị (FCM token) để gửi thông báo đẩy tới đúng điện thoại của người dùng.</summary>
public class DeviceToken
{
    public int Id { get; set; }
    public int UserId { get; set; }
    public string Token { get; set; } = "";
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
}

public class Favorite
{
    public int UserId { get; set; }
    public int ProductId { get; set; }
}
