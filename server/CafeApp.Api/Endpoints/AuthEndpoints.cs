using System.Collections.Concurrent;
using System.Security.Claims;
using System.Security.Cryptography;
using CafeApp.Api.Data;
using CafeApp.Api.Services;
using Microsoft.EntityFrameworkCore;

namespace CafeApp.Api.Endpoints;

public static class AuthEndpoints
{
    private sealed class ResetEntry
    {
        public string Code { get; init; } = "";
        public DateTime ExpiresAt { get; init; }
        public int Attempts { get; set; }
    }

    // Lưu mã OTP tạm trong bộ nhớ (môi trường demo, hết hạn sau 5 phút).
    private static readonly ConcurrentDictionary<string, ResetEntry> ResetCodes = new();

    public static void MapAuth(this WebApplication app)
    {
        var open = app.MapGroup("/api/auth");

        open.MapPost("/register", async (RegisterRequest req, AppDbContext db, TokenService tokens) =>
        {
            var name = (req.FullName ?? "").Trim();
            var phone = Phones.Normalize(req.Phone);
            var password = req.Password ?? "";

            if (name.Length == 0) return Api.Error(400, "Vui lòng nhập họ tên");
            if (name.Length > 40) return Api.Error(400, "Họ tên tối đa 40 ký tự");
            if (!Phones.IsValid(phone))
                return Api.Error(400, "Số điện thoại không hợp lệ (ví dụ: 0901234567)");
            if (password.Length < 6 || password.Length > 64)
                return Api.Error(400, "Mật khẩu phải có từ 6 đến 64 ký tự");

            if (await db.Users.AnyAsync(u => u.Phone == phone))
                return Api.Error(409, "Số điện thoại này đã được đăng ký");

            var user = new User
            {
                Phone = phone,
                FullName = name,
                PasswordHash = PasswordHasher.Hash(password),
                Role = Roles.Customer, // đăng ký công khai luôn là khách hàng
            };
            db.Users.Add(user);
            await db.SaveChangesAsync();

            return Results.Ok(new AuthResponse(tokens.Create(user), user.Phone, user.FullName, user.Role));
        });

        open.MapPost("/login", async (LoginRequest req, AppDbContext db, TokenService tokens) =>
        {
            var phone = Phones.Normalize(req.Phone);
            var user = await db.Users.FirstOrDefaultAsync(u => u.Phone == phone);

            if (user == null || !PasswordHasher.Verify(req.Password ?? "", user.PasswordHash))
                return Api.Error(401, "Số điện thoại hoặc mật khẩu không đúng");

            return Results.Ok(new AuthResponse(tokens.Create(user), user.Phone, user.FullName, user.Role));
        });

        open.MapPost("/forgot-password", async (ForgotPasswordRequest req, AppDbContext db) =>
        {
            var phone = Phones.Normalize(req.Phone);
            if (!Phones.IsValid(phone))
                return Api.Error(400, "Số điện thoại không hợp lệ (ví dụ: 0901234567)");

            var exists = await db.Users.AnyAsync(u => u.Phone == phone);
            if (!exists)
                return Api.Error(404, "Số điện thoại này chưa được đăng ký");

            var code = RandomNumberGenerator.GetInt32(100000, 1000000).ToString();
            ResetCodes[phone] = new ResetEntry
            {
                Code = code,
                ExpiresAt = DateTime.UtcNow.AddMinutes(5),
                Attempts = 0,
            };

            // Ở môi trường thật sẽ gửi SMS; hiện tại in ra console server và trả demoCode để kiểm thử.
            Console.WriteLine($"[OTP Quen Mat Khau] {phone}: {code}");
            return Results.Ok(new
            {
                message = "Đã tạo mã xác nhận OTP (hiệu lực 5 phút)",
                demoCode = code,
            });
        });

        open.MapPost("/reset-password", async (ResetPasswordRequest req, AppDbContext db) =>
        {
            var phone = Phones.Normalize(req.Phone);
            var code = (req.Code ?? "").Trim();
            var newPassword = req.NewPassword ?? "";

            if (!Phones.IsValid(phone))
                return Api.Error(400, "Số điện thoại không hợp lệ (ví dụ: 0901234567)");
            if (code.Length != 6)
                return Api.Error(400, "Mã xác nhận gồm 6 chữ số");
            if (newPassword.Length < 6 || newPassword.Length > 64)
                return Api.Error(400, "Mật khẩu mới phải có từ 6 đến 64 ký tự");

            if (!ResetCodes.TryGetValue(phone, out var entry))
                return Api.Error(400, "Chưa yêu cầu mã xác nhận hoặc mã đã hết hạn");

            if (DateTime.UtcNow > entry.ExpiresAt)
            {
                ResetCodes.TryRemove(phone, out _);
                return Api.Error(400, "Mã xác nhận đã hết hạn, vui lòng gửi lại mã mới");
            }

            if (entry.Attempts >= 5)
            {
                ResetCodes.TryRemove(phone, out _);
                return Api.Error(429, "Bạn đã nhập sai quá 5 lần, vui lòng gửi lại mã mới");
            }

            if (!string.Equals(entry.Code, code, StringComparison.Ordinal))
            {
                entry.Attempts++;
                return Api.Error(400, "Mã xác nhận không đúng");
            }

            var user = await db.Users.FirstOrDefaultAsync(u => u.Phone == phone);
            if (user == null)
                return Api.Error(404, "Không tìm thấy tài khoản");

            user.PasswordHash = PasswordHasher.Hash(newPassword);
            await db.SaveChangesAsync();
            ResetCodes.TryRemove(phone, out _);

            return Results.Ok(new { message = "Đặt lại mật khẩu thành công" });
        });

        var secured = app.MapGroup("/api/auth").RequireAuthorization();

        secured.MapPut("/profile", async (UpdateProfileRequest req, ClaimsPrincipal principal, AppDbContext db) =>
        {
            var name = (req.FullName ?? "").Trim();
            if (name.Length == 0) return Api.Error(400, "Vui lòng nhập họ tên");
            if (name.Length > 40) return Api.Error(400, "Họ tên tối đa 40 ký tự");

            var user = await db.Users.FirstOrDefaultAsync(u => u.Id == principal.CurrentUserId());
            if (user == null) return Api.Error(401, "Phiên đăng nhập không hợp lệ");

            user.FullName = name;
            await db.SaveChangesAsync();
            return Results.Ok(new { fullName = user.FullName });
        });

        secured.MapPost("/change-password", async (ChangePasswordRequest req, ClaimsPrincipal principal, AppDbContext db) =>
        {
            var user = await db.Users.FirstOrDefaultAsync(u => u.Id == principal.CurrentUserId());
            if (user == null) return Api.Error(401, "Phiên đăng nhập không hợp lệ");

            var oldPassword = req.OldPassword ?? "";
            var newPassword = req.NewPassword ?? "";

            if (!PasswordHasher.Verify(oldPassword, user.PasswordHash))
                return Api.Error(400, "Mật khẩu hiện tại không đúng");
            if (newPassword.Length < 6 || newPassword.Length > 64)
                return Api.Error(400, "Mật khẩu mới phải có từ 6 đến 64 ký tự");
            if (newPassword == oldPassword)
                return Api.Error(400, "Mật khẩu mới phải khác mật khẩu cũ");

            user.PasswordHash = PasswordHasher.Hash(newPassword);
            await db.SaveChangesAsync();
            return Results.Ok(new { message = "Đổi mật khẩu thành công" });
        });
    }
}
