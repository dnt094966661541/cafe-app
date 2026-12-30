using CafeApp.Api.Data;
using CafeApp.Api.Services;
using Microsoft.EntityFrameworkCore;

namespace CafeApp.Api.Endpoints;

/// <summary>Các chức năng dành riêng cho chủ quán (role Owner).</summary>
public static class AdminEndpoints
{
    private static readonly Dictionary<string, string[]> Transitions = new()
    {
        [OrderStatus.Pending] = new[] { OrderStatus.Preparing, OrderStatus.Cancelled },
        [OrderStatus.Preparing] = new[] { OrderStatus.Completed, OrderStatus.Cancelled },
    };

    public static void MapAdmin(this WebApplication app)
    {
        var admin = app.MapGroup("/api/admin")
            .RequireAuthorization(p => p.RequireRole(Roles.Owner));

        // ===== Đơn hàng =====
        admin.MapGet("/orders", async (AppDbContext db) =>
        {
            var orders = await db.Orders
                .Include(o => o.Items)
                .Include(o => o.User)
                .OrderByDescending(o => o.CreatedAt)
                .ToListAsync();

            return Results.Ok(orders
                .Select(o => Mapping.ToDto(o, o.User?.Phone ?? ""))
                .ToList());
        });

        admin.MapPut("/orders/{id:int}/status", async (int id, StatusRequest req, AppDbContext db) =>
        {
            var order = await db.Orders
                .Include(o => o.Items)
                .Include(o => o.User)
                .FirstOrDefaultAsync(o => o.Id == id);
            if (order == null) return Api.Error(404, "Không tìm thấy đơn hàng");

            var to = (req.Status ?? "").Trim();
            if (!Transitions.TryGetValue(order.Status, out var allowed) || !allowed.Contains(to))
            {
                return Api.Error(409,
                    $"Đơn {OrderFlow.Code(order)} vừa đổi trạng thái, vui lòng kiểm tra lại");
            }

            var reason = (req.Reason ?? "").Trim();
            if (reason.Length > Pricing.MaxReasonLength)
                return Api.Error(400, $"Lý do tối đa {Pricing.MaxReasonLength} ký tự");

            await OrderFlow.ChangeStatusAsync(db, order, to, reason);
            await db.SaveChangesAsync();
            return Results.Ok(Mapping.ToDto(order, order.User?.Phone ?? ""));
        });

        // Chủ quán xác nhận đã thu tiền / đã nhận chuyển khoản QR.
        admin.MapPut("/orders/{id:int}/payment", async (int id, PaymentStatusRequest req, AppDbContext db) =>
        {
            var order = await db.Orders
                .Include(o => o.Items)
                .Include(o => o.User)
                .FirstOrDefaultAsync(o => o.Id == id);
            if (order == null) return Api.Error(404, "Không tìm thấy đơn hàng");

            order.PaymentStatus = req.Paid ? PaymentStatuses.Paid : PaymentStatuses.Unpaid;
            order.UpdatedAt = DateTime.UtcNow;
            if (req.Paid)
                Notifier.To(db, order.UserId, $"Quán đã xác nhận thanh toán cho đơn {OrderFlow.Code(order)}");

            await db.SaveChangesAsync();
            return Results.Ok(Mapping.ToDto(order, order.User?.Phone ?? ""));
        });

        // Chủ quán phản hồi đánh giá của khách (có thể sửa lại phản hồi).
        admin.MapPut("/orders/{id:int}/reply", async (int id, ReplyRequest req, AppDbContext db) =>
        {
            var order = await db.Orders
                .Include(o => o.Items)
                .Include(o => o.User)
                .FirstOrDefaultAsync(o => o.Id == id);
            if (order == null) return Api.Error(404, "Không tìm thấy đơn hàng");
            if (order.Rating == 0)
                return Api.Error(409, "Đơn này chưa có đánh giá để phản hồi");

            var text = (req.Text ?? "").Trim();
            if (text.Length == 0) return Api.Error(400, "Vui lòng nhập nội dung phản hồi");
            if (text.Length > 300) return Api.Error(400, "Phản hồi tối đa 300 ký tự");

            order.OwnerReply = text;
            Notifier.To(db, order.UserId,
                $"Quán đã phản hồi đánh giá của bạn cho đơn {OrderFlow.Code(order)}");
            await db.SaveChangesAsync();
            return Results.Ok(Mapping.ToDto(order, order.User?.Phone ?? ""));
        });

        // ===== Chế độ tự động xử lý đơn =====
        admin.MapGet("/settings", (RuntimeState state) =>
            Results.Ok(new SettingsDto(state.AutoProcess)));

        admin.MapPut("/settings", (SettingsDto req, RuntimeState state) =>
        {
            state.AutoProcess = req.AutoProcess;
            return Results.Ok(new SettingsDto(state.AutoProcess));
        });

        // ===== Thực đơn =====
        admin.MapPost("/products", async (ProductRequest req, AppDbContext db) =>
        {
            var error = await ValidateProductAsync(db, null, req);
            if (error != null) return Api.Error(400, error);

            var product = new Product
            {
                CategoryId = req.CategoryId,
                Name = (req.Name ?? "").Trim(),
                Description = (req.Description ?? "").Trim(),
                Price = req.Price,
                Icon = Pricing.DefaultIcon(req.CategoryId),
                Available = true,
            };
            db.Products.Add(product);
            await db.SaveChangesAsync();
            return Results.Ok(Mapping.ToDto(product));
        });

        admin.MapPut("/products/{id:int}", async (int id, ProductRequest req, AppDbContext db) =>
        {
            var product = await db.Products.FirstOrDefaultAsync(p => p.Id == id);
            if (product == null) return Api.Error(404, "Không tìm thấy món này");

            var error = await ValidateProductAsync(db, id, req);
            if (error != null) return Api.Error(400, error);

            if (product.CategoryId != req.CategoryId)
                product.Icon = Pricing.DefaultIcon(req.CategoryId);

            product.CategoryId = req.CategoryId;
            product.Name = (req.Name ?? "").Trim();
            product.Description = (req.Description ?? "").Trim();
            product.Price = req.Price;
            await db.SaveChangesAsync();
            return Results.Ok(Mapping.ToDto(product));
        });

        admin.MapPut("/products/{id:int}/availability", async (int id, AvailabilityRequest req, AppDbContext db) =>
        {
            var product = await db.Products.FirstOrDefaultAsync(p => p.Id == id);
            if (product == null) return Api.Error(404, "Không tìm thấy món này");

            product.Available = req.Available;
            await db.SaveChangesAsync();
            return Results.Ok(Mapping.ToDto(product));
        });

        // ===== Mã giảm giá =====
        admin.MapGet("/coupons", async (AppDbContext db) =>
        {
            var list = await db.Coupons.OrderBy(c => c.Id).ToListAsync();
            return Results.Ok(list.Select(Mapping.ToDto).ToList());
        });

        admin.MapPost("/coupons", async (CreateCouponRequest req, AppDbContext db) =>
        {
            var code = (req.Code ?? "").Trim().ToUpperInvariant();
            if (code.Length < 3 || code.Length > 12 || !code.All(ch => (ch >= 'A' && ch <= 'Z') || (ch >= '0' && ch <= '9')))
                return Api.Error(400, "Mã gồm 3-12 ký tự chữ hoặc số, không dấu");
            if (await db.Coupons.AnyAsync(c => c.Code == code))
                return Api.Error(400, "Mã này đã tồn tại");

            if (req.IsPercent)
            {
                if (req.Value < 1 || req.Value > 50)
                    return Api.Error(400, "Phần trăm giảm phải từ 1 đến 50");
            }
            else if (req.Value < 1000 || req.Value > 200000)
            {
                return Api.Error(400, "Số tiền giảm phải từ 1.000đ đến 200.000đ");
            }
            if (req.MinSubtotal < 0 || req.MinSubtotal > 1000000)
                return Api.Error(400, "Đơn tối thiểu phải từ 0 đến 1.000.000đ");
            if (req.MaxDiscount < 0 || req.MaxDiscount > 200000)
                return Api.Error(400, "Mức giảm tối đa phải từ 0 đến 200.000đ");
            if (!req.IsPercent && req.MinSubtotal > 0 && req.Value > req.MinSubtotal)
                return Api.Error(400, "Số tiền giảm không được lớn hơn đơn tối thiểu");

            var description = req.IsPercent ? $"Giảm {req.Value}%" : $"Giảm {Pricing.Money(req.Value)}";
            if (req.IsPercent && req.MaxDiscount > 0)
                description += $" (tối đa {Pricing.Money(req.MaxDiscount)})";
            if (req.MinSubtotal > 0)
                description += $" cho đơn từ {Pricing.Money(req.MinSubtotal)}";

            var coupon = new Coupon
            {
                Code = code,
                Description = description,
                MinSubtotal = req.MinSubtotal,
                Percent = req.IsPercent ? req.Value : 0,
                Amount = req.IsPercent ? 0 : req.Value,
                MaxDiscount = req.IsPercent ? req.MaxDiscount : 0,
                Active = true,
            };
            db.Coupons.Add(coupon);
            await db.SaveChangesAsync();
            return Results.Ok(Mapping.ToDto(coupon));
        });

        admin.MapPut("/coupons/{code}/active", async (string code, ActiveRequest req, AppDbContext db) =>
        {
            var key = code.Trim().ToUpperInvariant();
            var coupon = await db.Coupons.FirstOrDefaultAsync(c => c.Code == key);
            if (coupon == null) return Api.Error(404, "Không tìm thấy mã giảm giá");

            coupon.Active = req.Active;
            await db.SaveChangesAsync();
            return Results.Ok(Mapping.ToDto(coupon));
        });
    }

    private static async Task<string?> ValidateProductAsync(AppDbContext db, int? id, ProductRequest r)
    {
        var name = (r.Name ?? "").Trim();
        if (name.Length == 0) return "Vui lòng nhập tên món";
        if (name.Length > 40) return "Tên món tối đa 40 ký tự";
        if ((r.Description ?? "").Trim().Length > 80) return "Mô tả tối đa 80 ký tự";
        if (r.Price < 1000 || r.Price > 1000000) return "Giá phải từ 1.000đ đến 1.000.000đ";

        if (!await db.Categories.AnyAsync(c => c.Id == r.CategoryId))
            return "Nhóm món không hợp lệ";

        var key = Text.Fold(name);
        var all = await db.Products.ToListAsync();
        if (all.Any(p => p.Id != id && Text.Fold(p.Name) == key))
            return "Đã có món trùng tên trong thực đơn";

        return null;
    }
}
