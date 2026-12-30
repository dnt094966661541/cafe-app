using CafeApp.Api.Data;
using Microsoft.EntityFrameworkCore;

namespace CafeApp.Api.Endpoints;

public static class MenuEndpoints
{
    public static void MapMenu(this WebApplication app)
    {
        // Thực đơn công khai: gồm cả món đã hết hàng (cờ available), ứng dụng tự ẩn.
        app.MapGet("/api/menu", async (AppDbContext db) =>
        {
            var categories = await db.Categories
                .OrderBy(c => c.Id)
                .Select(c => new CategoryDto(c.Id, c.Name))
                .ToListAsync();

            var list = await db.Products.OrderBy(p => p.Id).ToListAsync();

            // Số phần đã bán = tổng số lượng trong các đơn đã hoàn thành.
            var rows = await (from i in db.OrderItems
                              join o in db.Orders on i.OrderId equals o.Id
                              where o.Status == OrderStatus.Completed
                              select new { i.ProductId, i.Quantity }).ToListAsync();
            var sold = rows
                .GroupBy(r => r.ProductId)
                .ToDictionary(g => g.Key, g => g.Sum(r => r.Quantity));

            var products = list
                .Select(p => Mapping.ToDto(p, sold.TryGetValue(p.Id, out var q) ? q : 0))
                .ToList();

            return Results.Ok(new MenuDto(categories, products));
        });

        // Chỉ các mã đang bật.
        app.MapGet("/api/coupons", async (AppDbContext db) =>
        {
            var list = await db.Coupons.Where(c => c.Active).OrderBy(c => c.Id).ToListAsync();
            return Results.Ok(list.Select(Mapping.ToDto).ToList());
        }).RequireAuthorization();
    }
}
