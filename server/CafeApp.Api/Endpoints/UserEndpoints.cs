using System.Security.Claims;
using CafeApp.Api.Data;
using CafeApp.Api.Services;
using Microsoft.EntityFrameworkCore;

namespace CafeApp.Api.Endpoints;

/// <summary>Món yêu thích, điểm thưởng/voucher và thông báo của từng người dùng.</summary>
public static class UserEndpoints
{
    public static void MapUserData(this WebApplication app)
    {
        // ===== Món yêu thích =====
        var fav = app.MapGroup("/api/favorites").RequireAuthorization();

        fav.MapGet("/", async (ClaimsPrincipal principal, AppDbContext db) =>
        {
            var userId = principal.CurrentUserId();
            var ids = await db.Favorites
                .Where(f => f.UserId == userId)
                .Select(f => f.ProductId)
                .ToListAsync();
            return Results.Ok(ids);
        });

        fav.MapPost("/{productId:int}/toggle", async (int productId, ClaimsPrincipal principal, AppDbContext db) =>
        {
            var userId = principal.CurrentUserId();
            if (!await db.Products.AnyAsync(p => p.Id == productId))
                return Api.Error(404, "Không tìm thấy món này");

            var existing = await db.Favorites
                .FirstOrDefaultAsync(f => f.UserId == userId && f.ProductId == productId);

            bool isFavorite;
            if (existing != null)
            {
                db.Favorites.Remove(existing);
                isFavorite = false;
            }
            else
            {
                db.Favorites.Add(new Favorite { UserId = userId, ProductId = productId });
                isFavorite = true;
            }
            await db.SaveChangesAsync();
            return Results.Ok(new FavoriteDto(isFavorite));
        });

        // ===== Điểm thưởng và voucher =====
        var rewards = app.MapGroup("/api/rewards").RequireAuthorization();

        rewards.MapGet("/", async (ClaimsPrincipal principal, AppDbContext db) =>
        {
            var user = await db.Users.FirstOrDefaultAsync(u => u.Id == principal.CurrentUserId());
            if (user == null) return Api.Error(401, "Phiên đăng nhập không hợp lệ");
            return Results.Ok(await BuildRewardsAsync(db, user));
        });

        rewards.MapPost("/redeem", async (RedeemRequest req, ClaimsPrincipal principal, AppDbContext db) =>
        {
            var user = await db.Users.FirstOrDefaultAsync(u => u.Id == principal.CurrentUserId());
            if (user == null) return Api.Error(401, "Phiên đăng nhập không hợp lệ");

            if (!Pricing.RewardOptions.TryGetValue(req.Points, out var amount))
                return Api.Error(400, "Mức đổi điểm không hợp lệ");

            var totals = await db.Orders
                .Where(o => o.UserId == user.Id && o.Status == OrderStatus.Completed)
                .Select(o => o.Total)
                .ToListAsync();
            var earned = totals.Sum(t => t / Pricing.PointUnit);

            if (earned - user.PointsSpent < req.Points)
                return Api.Error(400, "Bạn chưa đủ điểm để đổi");

            user.PointsSpent += req.Points;
            db.Vouchers.Add(new Voucher { UserId = user.Id, Amount = amount });
            await db.SaveChangesAsync();

            return Results.Ok(await BuildRewardsAsync(db, user));
        });

        // ===== Thiết bị nhận thông báo đẩy (Firebase) =====
        var devices = app.MapGroup("/api/devices").RequireAuthorization();

        devices.MapPost("/", async (DeviceRequest req, ClaimsPrincipal principal, AppDbContext db) =>
        {
            var token = (req.Token ?? "").Trim();
            if (token.Length < 20 || token.Length > 300)
                return Api.Error(400, "Mã thiết bị không hợp lệ");

            var userId = principal.CurrentUserId();
            var existing = await db.DeviceTokens.FirstOrDefaultAsync(d => d.Token == token);
            if (existing == null)
            {
                db.DeviceTokens.Add(new DeviceToken { UserId = userId, Token = token });
            }
            else
            {
                // Cùng một điện thoại đăng nhập tài khoản khác thì chuyển sang người mới.
                existing.UserId = userId;
                existing.UpdatedAt = DateTime.UtcNow;
            }
            await db.SaveChangesAsync();
            return Results.Ok(new { registered = true });
        });

        devices.MapPost("/unregister", async (DeviceRequest req, ClaimsPrincipal principal, AppDbContext db) =>
        {
            var token = (req.Token ?? "").Trim();
            var userId = principal.CurrentUserId();
            var existing = await db.DeviceTokens
                .FirstOrDefaultAsync(d => d.Token == token && d.UserId == userId);
            if (existing != null)
            {
                db.DeviceTokens.Remove(existing);
                await db.SaveChangesAsync();
            }
            return Results.Ok(new { unregistered = true });
        });

        // Gửi một thông báo thử tới chính người đang đăng nhập (để kiểm tra Firebase).
        devices.MapPost("/test", async (ClaimsPrincipal principal, AppDbContext db, PushService push) =>
        {
            var userId = principal.CurrentUserId();
            Notifier.To(db, userId, "Đây là thông báo thử từ máy chủ Cà Phê App");
            await db.SaveChangesAsync();
            return Results.Ok(new { pushEnabled = push.Enabled });
        });

        // ===== Thông báo =====
        var notices = app.MapGroup("/api/notifications").RequireAuthorization();

        notices.MapGet("/", async (ClaimsPrincipal principal, AppDbContext db) =>
        {
            var userId = principal.CurrentUserId();
            var list = await db.Notifications
                .Where(n => n.UserId == userId)
                .OrderByDescending(n => n.Id)
                .Take(30)
                .ToListAsync();
            return Results.Ok(list
                .Select(n => new NoticeDto(n.Id, n.Message, n.CreatedAt, n.IsRead))
                .ToList());
        });

        notices.MapPost("/read-all", async (ClaimsPrincipal principal, AppDbContext db) =>
        {
            var userId = principal.CurrentUserId();
            var unread = await db.Notifications
                .Where(n => n.UserId == userId && !n.IsRead)
                .ToListAsync();
            foreach (var n in unread) n.IsRead = true;
            await db.SaveChangesAsync();
            return Results.Ok(new { updated = unread.Count });
        });

        notices.MapDelete("/", async (ClaimsPrincipal principal, AppDbContext db) =>
        {
            var userId = principal.CurrentUserId();
            var all = await db.Notifications.Where(n => n.UserId == userId).ToListAsync();
            db.Notifications.RemoveRange(all);
            await db.SaveChangesAsync();
            return Results.Ok(new { deleted = all.Count });
        });
    }

    private static async Task<RewardsDto> BuildRewardsAsync(AppDbContext db, User user)
    {
        var vouchers = await db.Vouchers
            .Where(v => v.UserId == user.Id)
            .OrderBy(v => v.Id)
            .ToListAsync();

        return new RewardsDto(
            user.PointsSpent,
            vouchers.Select(v => new VoucherDto(v.Id, v.Amount, v.Used)).ToList());
    }
}
