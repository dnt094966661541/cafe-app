using CafeApp.Api.Data;
using Microsoft.EntityFrameworkCore;

namespace CafeApp.Api.Services;

/// <summary>Trạng thái dùng chung trong lúc server chạy.</summary>
public class RuntimeState
{
    /// <summary>Bật: đơn mới tự chuyển trạng thái (mô phỏng quán). Tắt: chủ quán tự xử lý.</summary>
    public volatile bool AutoProcess = true;

    /// <summary>Chỉ tự xử lý các đơn được tạo sau khi server khởi động.</summary>
    public readonly DateTime StartedAt = DateTime.UtcNow;
}

/// <summary>
/// Mô phỏng quán xử lý đơn: sau 8 giây chuyển "Đang pha chế", thêm 12 giây nữa chuyển "Hoàn thành".
/// Chủ quán có thể tắt chế độ này trong ứng dụng để tự xử lý.
/// </summary>
public class AutoProcessService : BackgroundService
{
    private readonly IServiceScopeFactory _scopes;
    private readonly RuntimeState _state;
    private readonly ILogger<AutoProcessService> _log;

    public AutoProcessService(
        IServiceScopeFactory scopes,
        RuntimeState state,
        ILogger<AutoProcessService> log)
    {
        _scopes = scopes;
        _state = state;
        _log = log;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                if (_state.AutoProcess) await TickAsync(stoppingToken);
            }
            catch (Exception ex) when (ex is not OperationCanceledException)
            {
                _log.LogWarning(ex, "Lỗi khi tự xử lý đơn hàng");
            }

            try
            {
                await Task.Delay(TimeSpan.FromSeconds(2), stoppingToken);
            }
            catch (OperationCanceledException)
            {
                break;
            }
        }
    }

    private async Task TickAsync(CancellationToken ct)
    {
        using var scope = _scopes.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();

        var now = DateTime.UtcNow;
        var prepareBefore = now.AddSeconds(-8);
        var completeBefore = now.AddSeconds(-12);
        var started = _state.StartedAt;

        var orders = await db.Orders
            .Where(o => o.CreatedAt >= started &&
                ((o.Status == OrderStatus.Pending && o.UpdatedAt <= prepareBefore) ||
                 (o.Status == OrderStatus.Preparing && o.UpdatedAt <= completeBefore)))
            .ToListAsync(ct);

        if (orders.Count == 0) return;

        foreach (var order in orders)
        {
            var next = order.Status == OrderStatus.Pending
                ? OrderStatus.Preparing
                : OrderStatus.Completed;
            await OrderFlow.ChangeStatusAsync(db, order, next);
        }
        await db.SaveChangesAsync(ct);
    }
}
