using System.Security.Claims;
using CafeApp.Api.Data;
using CafeApp.Api.Services;
using Microsoft.EntityFrameworkCore;

namespace CafeApp.Api.Endpoints;

/// <summary>Đơn hàng của khách. Server tự tính lại mọi khoản tiền, không tin số liệu từ ứng dụng.</summary>
public static class OrderEndpoints
{
    public static void MapOrders(this WebApplication app)
    {
        var g = app.MapGroup("/api/orders").RequireAuthorization();

        g.MapGet("/", async (ClaimsPrincipal principal, AppDbContext db) =>
        {
            var userId = principal.CurrentUserId();
            var user = await db.Users.FirstOrDefaultAsync(u => u.Id == userId);
            if (user == null) return Api.Error(401, "Phiên đăng nhập không hợp lệ");

            var orders = await db.Orders
                .Include(o => o.Items)
                .Where(o => o.UserId == userId)
                .OrderByDescending(o => o.CreatedAt)
                .ToListAsync();

            return Results.Ok(orders.Select(o => Mapping.ToDto(o, user.Phone)).ToList());
        });

        g.MapPost("/", async (PlaceOrderRequest req, ClaimsPrincipal principal, AppDbContext db) =>
        {
            var user = await db.Users.FirstOrDefaultAsync(u => u.Id == principal.CurrentUserId());
            if (user == null) return Api.Error(401, "Phiên đăng nhập không hợp lệ");
            if (user.Role == Roles.Owner)
                return Api.Error(403, "Tài khoản chủ quán không thể đặt hàng");

            // ----- Các món -----
            var lines = req.Items ?? new List<OrderItemRequest>();
            if (lines.Count == 0) return Api.Error(400, "Giỏ hàng đang trống");
            if (lines.Count > 50) return Api.Error(400, "Giỏ hàng có quá nhiều món");

            var ids = lines.Select(l => l.ProductId).Distinct().ToList();
            var products = await db.Products
                .Where(p => ids.Contains(p.Id))
                .ToDictionaryAsync(p => p.Id);

            var items = new List<OrderItem>();
            foreach (var line in lines)
            {
                if (!products.TryGetValue(line.ProductId, out var product))
                    return Api.Error(400, "Có món không còn trong thực đơn");
                if (!product.Available)
                    return Api.Error(409, $"Món \"{product.Name}\" hiện đã hết hàng");
                if (line.Quantity < 1 || line.Quantity > Pricing.MaxQuantity)
                    return Api.Error(400, $"Số lượng mỗi món phải từ 1 đến {Pricing.MaxQuantity}");

                string? size = null;
                if (product.CategoryId != Pricing.NoSizeCategoryId)
                {
                    size = string.IsNullOrWhiteSpace(line.Size) ? "S" : line.Size.Trim().ToUpperInvariant();
                    if (!Pricing.SizeExtras.ContainsKey(size))
                        return Api.Error(400, "Size không hợp lệ");
                }

                var itemNote = (line.Note ?? "").Trim();
                if (itemNote.Length > 100)
                    return Api.Error(400, "Ghi chú của món tối đa 100 ký tự");

                items.Add(new OrderItem
                {
                    ProductId = product.Id,
                    ProductName = product.Name,
                    CategoryId = product.CategoryId,
                    Icon = product.Icon,
                    BasePrice = product.Price, // giá tại thời điểm đặt
                    Size = size,
                    Note = itemNote,
                    Quantity = line.Quantity,
                });
            }

            var subtotal = items.Sum(Pricing.LineTotal);

            // ----- Nhận món -----
            var f = req.Fulfillment;
            var type = f?.Type;
            if (!FulfillmentTypes.IsValid(type))
                return Api.Error(400, "Hình thức nhận món không hợp lệ");

            var tableNo = "";
            var address = "";
            if (type == FulfillmentTypes.DineIn)
            {
                if (!int.TryParse((f?.TableNo ?? "").Trim(), out var table) || table < 1 || table > 99)
                    return Api.Error(400, "Vui lòng nhập số bàn từ 1 đến 99");
                tableNo = table.ToString();
            }
            else if (type == FulfillmentTypes.Delivery)
            {
                address = (f?.Address ?? "").Trim();
                if (address.Length < 10)
                    return Api.Error(400, "Vui lòng nhập địa chỉ giao hàng đầy đủ (ít nhất 10 ký tự)");
                if (address.Length > 200)
                    return Api.Error(400, "Địa chỉ tối đa 200 ký tự");
            }

            var note = (req.Note ?? "").Trim();
            if (note.Length > 200) return Api.Error(400, "Ghi chú tối đa 200 ký tự");

            var pickupMinutes = req.PickupMinutes ?? 0;
            if (!Pricing.PickupOptions.Contains(pickupMinutes))
                return Api.Error(400, "Thời gian nhận món không hợp lệ");

            var paymentMethod = string.IsNullOrWhiteSpace(req.PaymentMethod)
                ? PaymentMethods.Cash
                : req.PaymentMethod.Trim();
            if (!PaymentMethods.IsValid(paymentMethod))
                return Api.Error(400, "Phương thức thanh toán không hợp lệ");

            // ----- Giảm giá: mã hoặc voucher, không dùng cả hai -----
            var discount = 0;
            Voucher? voucher = null;
            var couponCode = (req.CouponCode ?? "").Trim().ToUpperInvariant();

            if (req.VoucherId != null && couponCode.Length > 0)
                return Api.Error(400, "Mỗi đơn chỉ dùng một mã giảm giá hoặc một voucher");

            if (req.VoucherId != null)
            {
                var voucherId = req.VoucherId.Value;
                voucher = await db.Vouchers.FirstOrDefaultAsync(v => v.Id == voucherId && v.UserId == user.Id);
                if (voucher == null) return Api.Error(400, "Voucher không tồn tại");
                if (voucher.Used) return Api.Error(409, "Voucher này đã được sử dụng");
                if (subtotal < Pricing.VoucherMinSubtotal)
                    return Api.Error(400, $"Đơn hàng cần tối thiểu {Pricing.Money(Pricing.VoucherMinSubtotal)}");

                discount = Math.Min(voucher.Amount, subtotal);
            }
            else if (couponCode.Length > 0)
            {
                var coupon = await db.Coupons.FirstOrDefaultAsync(c => c.Code == couponCode);
                if (coupon == null || !coupon.Active)
                    return Api.Error(400, "Mã giảm giá không tồn tại hoặc đã bị tắt");
                if (subtotal < coupon.MinSubtotal)
                    return Api.Error(400, $"Đơn hàng cần tối thiểu {Pricing.Money(coupon.MinSubtotal)}");

                discount = Math.Min(Pricing.CouponDiscount(coupon, subtotal), subtotal);
            }

            var afterDiscount = subtotal - discount;
            var shipping = type == FulfillmentTypes.Delivery ? Pricing.ShippingFee(afterDiscount) : 0;

            var summary = string.Join(", ", items.Select(Pricing.Describe));
            if (note.Length > 0) summary += $" (Ghi chú: {note})";
            if (summary.Length > 1000) summary = summary.Substring(0, 997) + "...";

            var now = DateTime.UtcNow;
            var order = new Order
            {
                UserId = user.Id,
                CreatedAt = now,
                UpdatedAt = now,
                Total = afterDiscount + shipping,
                Discount = discount,
                ShippingFee = shipping,
                Status = OrderStatus.Pending,
                Summary = summary,
                FulfillmentType = type!,
                TableNo = tableNo,
                Address = address,
                Note = note,
                Items = items,
                PickupAt = pickupMinutes > 0 ? now.AddMinutes(pickupMinutes) : null,
                PaymentMethod = paymentMethod,
                PaymentStatus = PaymentStatuses.Unpaid,
            };

            if (voucher != null)
            {
                voucher.Used = true;
            }
            db.Orders.Add(order);
            await db.SaveChangesAsync();

            if (voucher != null)
            {
                order.VoucherId = voucher.Id;
            }

            var paymentLabel = paymentMethod == PaymentMethods.Qr ? "Chuyển khoản QR" : "Tiền mặt";
            await Notifier.ToOwnersAsync(db,
                $"Có đơn mới {OrderFlow.Code(order)} ({Pricing.Money(order.Total)} - {paymentLabel}) từ {Phones.Mask(user.Phone)}");
            await db.SaveChangesAsync();

            return Results.Ok(Mapping.ToDto(order, user.Phone));
        });

        g.MapPost("/{id:int}/cancel", async (int id, ClaimsPrincipal principal, AppDbContext db) =>
        {
            var userId = principal.CurrentUserId();
            var order = await db.Orders
                .Include(o => o.Items)
                .Include(o => o.User)
                .FirstOrDefaultAsync(o => o.Id == id && o.UserId == userId);
            if (order == null) return Api.Error(404, "Không tìm thấy đơn hàng");

            if (order.Status != OrderStatus.Pending)
            {
                return Api.Error(409,
                    $"Đơn {OrderFlow.Code(order)} đã được quán nhận nên không thể hủy");
            }

            order.Status = OrderStatus.Cancelled;
            order.UpdatedAt = DateTime.UtcNow;
            order.CancelReason = "Khách tự hủy";
            await OrderFlow.RefundVoucherAsync(db, order);

            var phone = order.User?.Phone ?? "";
            await Notifier.ToOwnersAsync(db,
                $"Khách {Phones.Mask(phone)} đã hủy đơn {OrderFlow.Code(order)}");
            await db.SaveChangesAsync();

            return Results.Ok(Mapping.ToDto(order, phone));
        });

        g.MapPost("/{id:int}/review", async (int id, ReviewRequest req, ClaimsPrincipal principal, AppDbContext db) =>
        {
            var userId = principal.CurrentUserId();
            var order = await db.Orders
                .Include(o => o.Items)
                .Include(o => o.User)
                .FirstOrDefaultAsync(o => o.Id == id && o.UserId == userId);
            if (order == null) return Api.Error(404, "Không tìm thấy đơn hàng");

            if (order.Status != OrderStatus.Completed)
                return Api.Error(409, "Chỉ đánh giá được đơn đã hoàn thành");
            if (order.Rating > 0)
                return Api.Error(409, "Bạn đã đánh giá đơn này rồi");

            var text = (req.Text ?? "").Trim();
            if (text.Length > 200) return Api.Error(400, "Nhận xét tối đa 200 ký tự");

            order.Rating = Math.Clamp(req.Stars, 1, 5);
            order.Review = text;
            await db.SaveChangesAsync();

            return Results.Ok(Mapping.ToDto(order, order.User?.Phone ?? ""));
        });
    }
}
