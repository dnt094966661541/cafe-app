using CafeApp.Api.Data;
using FirebaseAdmin;
using FirebaseAdmin.Messaging;
using Google.Apis.Auth.OAuth2;
using Microsoft.EntityFrameworkCore;

namespace CafeApp.Api.Services;

/// <summary>
/// Gửi thông báo đẩy tới điện thoại qua Firebase Cloud Messaging.
/// Nếu chưa cấu hình Firebase (thiếu file khóa) thì bỏ qua êm, ứng dụng vẫn chạy bình thường
/// và thông báo vẫn hiện trong ứng dụng.
/// </summary>
public class PushService
{
    private readonly IServiceScopeFactory _scopes;
    private readonly ILogger<PushService> _log;
    private readonly bool _enabled;

    public PushService(IConfiguration config, IServiceScopeFactory scopes, ILogger<PushService> log)
    {
        _scopes = scopes;
        _log = log;

        var file = config["Firebase:CredentialsFile"];
        if (string.IsNullOrWhiteSpace(file) || !File.Exists(file))
        {
            _log.LogInformation("Chưa có file khóa Firebase ({File}). Thông báo đẩy đang tắt.", file);
            return;
        }

        try
        {
            if (FirebaseApp.DefaultInstance == null)
            {
                FirebaseApp.Create(new AppOptions
                {
                    Credential = CredentialFactory.FromFile<ServiceAccountCredential>(file).ToGoogleCredential(),
                });
            }
            _enabled = true;
            _log.LogInformation("Đã bật thông báo đẩy Firebase.");
        }
        catch (Exception ex)
        {
            _log.LogWarning(ex, "Không đọc được file khóa Firebase. Thông báo đẩy đang tắt.");
        }
    }

    public bool Enabled => _enabled;

    /// <summary>Đưa vào hàng đợi, gửi ở nền để không làm chậm yêu cầu đang xử lý.</summary>
    public void Enqueue(IReadOnlyList<(int UserId, string Message)> items)
    {
        if (!_enabled || items.Count == 0) return;
        _ = Task.Run(() => SendAsync(items));
    }

    private async Task SendAsync(IReadOnlyList<(int UserId, string Message)> items)
    {
        try
        {
            using var scope = _scopes.CreateScope();
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();

            var userIds = items.Select(i => i.UserId).Distinct().ToList();
            var devices = await db.DeviceTokens
                .Where(d => userIds.Contains(d.UserId))
                .ToListAsync();

            var changed = false;
            foreach (var item in items)
            {
                foreach (var device in devices.Where(d => d.UserId == item.UserId).ToList())
                {
                    try
                    {
                        await FirebaseMessaging.DefaultInstance.SendAsync(new Message
                        {
                            Fid = device.Token,
                            Notification = new FirebaseAdmin.Messaging.Notification
                            {
                                Title = "Cà Phê App",
                                Body = item.Message,
                            },
                            Data = new Dictionary<string, string> { { "type", "notice" } },
                            Android = new AndroidConfig { Priority = Priority.High },
                        });
                    }
                    catch (FirebaseMessagingException ex)
                        when (ex.MessagingErrorCode == MessagingErrorCode.Unregistered ||
                              ex.MessagingErrorCode == MessagingErrorCode.InvalidArgument)
                    {
                        // Điện thoại đã gỡ app hoặc mã không còn dùng được: xóa khỏi danh sách.
                        db.DeviceTokens.Remove(device);
                        changed = true;
                    }
                    catch (Exception ex)
                    {
                        _log.LogWarning(ex, "Gửi thông báo đẩy thất bại");
                    }
                }
            }

            if (changed) await db.SaveChangesAsync();
        }
        catch (Exception ex)
        {
            _log.LogWarning(ex, "Lỗi khi gửi thông báo đẩy");
        }
    }
}
