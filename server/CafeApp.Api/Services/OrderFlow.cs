using CafeApp.Api.Data;
using Microsoft.EntityFrameworkCore;

namespace CafeApp.Api.Services;

public static class Notifier
{
    public static void To(AppDbContext db, int userId, string message)
    {
        db.Notifications.Add(new Notification
        {
            UserId = userId,
            Message = message,
            CreatedAt = DateTime.UtcNow,
        });
    }

    public static async Task ToOwnersAsync(AppDbContext db, string message)
    {
        var ids = await db.Users
            .Where(u => u.Role == Roles.Owner)
            .Select(u => u.Id)
            .ToListAsync();
        foreach (var id in ids) To(db, id, message);
    }
}

/// <summary>Các thao tác đổi trạng thái đơn, dùng chung cho khách, chủ quán và chế độ tự động.</summary>
public static class OrderFlow
{
    public static string Code(Order o) => $"#{o.Id:000}";

    /// <summary>Hoàn lại voucher đã dùng cho đơn. Trả về true nếu có voucher được hoàn.</summary>
    public static async Task<bool> RefundVoucherAsync(AppDbContext db, Order order)
    {
        if (order.VoucherId is null) return false;

        var voucherId = order.VoucherId.Value;
        order.VoucherId = null;

        var voucher = await db.Vouchers.FirstOrDefaultAsync(v => v.Id == voucherId);
        if (voucher == null) return false;

        voucher.Used = false;
        return true;
    }

    /// <summary>Đổi trạng thái đơn và gửi thông báo cho khách. Chưa gọi SaveChanges.</summary>
    public static async Task ChangeStatusAsync(
        AppDbContext db, Order order, string to, string? reason = null)
    {
        order.Status = to;
        order.UpdatedAt = DateTime.UtcNow;
        if (to == OrderStatus.Cancelled) order.CancelReason = (reason ?? "").Trim();

        var refunded = false;
        if (to == OrderStatus.Cancelled)
            refunded = await RefundVoucherAsync(db, order);

        var code = Code(order);
        string message;
        if (to == OrderStatus.Preparing)
        {
            message = $"Đơn {code} đang được pha chế";
        }
        else if (to == OrderStatus.Completed)
        {
            message = order.FulfillmentType == FulfillmentTypes.Delivery
                ? $"Đơn {code} đã xong và đang được giao đến bạn!"
                : $"Đơn {code} đã sẵn sàng, mời bạn nhận món!";
        }
        else
        {
            message = $"Quán đã hủy đơn {code}";
            if (order.CancelReason.Length > 0) message += $". Lý do: {order.CancelReason}";
            if (refunded) message += ". Voucher của bạn đã được hoàn lại";
        }

        Notifier.To(db, order.UserId, message);
    }
}
