using CafeApp.Api.Services;
using Microsoft.EntityFrameworkCore;

namespace CafeApp.Api.Data;

/// <summary>Dữ liệu mẫu, chỉ nạp khi cơ sở dữ liệu còn trống.</summary>
public static class Seed
{
    public static async Task RunAsync(AppDbContext db)
    {
        if (await db.Users.AnyAsync()) return;

        // ----- Tài khoản -----
        var owner = new User { Phone = "0900000000", FullName = "Chủ quán", PasswordHash = PasswordHasher.Hash("admin123"), Role = Roles.Owner };
        var demo = new User { Phone = "0901234567", FullName = "Khách hàng", PasswordHash = PasswordHasher.Hash("123456") };
        var khachA = new User { Phone = "0911111111", FullName = "Nguyễn Văn A", PasswordHash = PasswordHasher.Hash("123456") };
        var khachB = new User { Phone = "0922222222", FullName = "Trần Thị B", PasswordHash = PasswordHasher.Hash("123456") };
        db.Users.AddRange(owner, demo, khachA, khachB);

        // ----- Thực đơn -----
        var caPhe = new Category { Name = "Cà phê" };
        var tra = new Category { Name = "Trà" };
        var sinhTo = new Category { Name = "Sinh tố" };
        var banh = new Category { Name = "Bánh" };
        db.Categories.Add(caPhe);
        db.Categories.Add(tra);
        db.Categories.Add(sinhTo);
        db.Categories.Add(banh);
        await db.SaveChangesAsync();

        var products = new List<Product>
        {
            new() { CategoryId = caPhe.Id, Name = "Cà phê đen đá", Description = "Đậm đà, vị cà phê Việt truyền thống", Price = 25000, Icon = "☕" },
            new() { CategoryId = caPhe.Id, Name = "Cà phê sữa đá", Description = "Cà phê phin pha cùng sữa đặc", Price = 29000, Icon = "☕" },
            new() { CategoryId = caPhe.Id, Name = "Bạc xỉu", Description = "Nhiều sữa, ít cà phê, ngọt dịu", Price = 32000, Icon = "🥛" },
            new() { CategoryId = caPhe.Id, Name = "Cappuccino", Description = "Espresso, sữa nóng và lớp bọt mịn", Price = 45000, Icon = "☕" },
            new() { CategoryId = tra.Id, Name = "Trà đào cam sả", Description = "Trà đen, đào miếng, cam và sả", Price = 39000, Icon = "🍑" },
            new() { CategoryId = tra.Id, Name = "Trà vải", Description = "Trà thơm kèm vải thiều ngọt mát", Price = 39000, Icon = "🍵" },
            new() { CategoryId = sinhTo.Id, Name = "Sinh tố bơ", Description = "Bơ sáp xay cùng sữa, béo mịn", Price = 45000, Icon = "🥑" },
            new() { CategoryId = sinhTo.Id, Name = "Sinh tố dâu", Description = "Dâu tươi xay mát lạnh", Price = 42000, Icon = "🍓" },
            new() { CategoryId = banh.Id, Name = "Bánh tiramisu", Description = "Vị cà phê và kem phô mai", Price = 38000, Icon = "🍰" },
            new() { CategoryId = banh.Id, Name = "Bánh croissant", Description = "Bơ thơm, vỏ giòn nhiều lớp", Price = 30000, Icon = "🥐" },
        };
        db.Products.AddRange(products);

        // ----- Mã giảm giá -----
        db.Coupons.AddRange(
            new Coupon { Code = "CAFE10", Description = "Giảm 10% (tối đa 30.000đ)", Percent = 10, MaxDiscount = 30000 },
            new Coupon { Code = "GIAM20K", Description = "Giảm 20.000đ cho đơn từ 100.000đ", MinSubtotal = 100000, Amount = 20000 },
            new Coupon { Code = "FREE5", Description = "Giảm 5.000đ", Amount = 5000 });
        await db.SaveChangesAsync();

        // ----- Đơn hàng mẫu -----
        Product P(string name) => products.First(p => p.Name == name);

        OrderItem Line(string product, int qty, string? size = null) => new()
        {
            ProductId = P(product).Id,
            ProductName = product,
            CategoryId = P(product).CategoryId,
            Icon = P(product).Icon,
            BasePrice = P(product).Price,
            Size = size,
            Note = "",
            Quantity = qty,
        };

        Order Make(User user, TimeSpan ago, string status, List<OrderItem> items,
            string type = FulfillmentTypes.DineIn, string table = "", string address = "",
            int rating = 0, string review = "", string reply = "")
        {
            var subtotal = items.Sum(Pricing.LineTotal);
            var fee = type == FulfillmentTypes.Delivery ? Pricing.ShippingFee(subtotal) : 0;
            var created = DateTime.UtcNow - ago;
            return new Order
            {
                UserId = user.Id,
                CreatedAt = created,
                UpdatedAt = created,
                Total = subtotal + fee,
                ShippingFee = fee,
                Status = status,
                Summary = string.Join(", ", items.Select(Pricing.Describe)),
                FulfillmentType = type,
                TableNo = table,
                Address = address,
                Rating = rating,
                Review = review,
                OwnerReply = reply,
                Items = items,
            };
        }

        db.Orders.AddRange(
            // Hai đơn của tài khoản khách demo.
            Make(demo, TimeSpan.FromDays(2), OrderStatus.Completed,
                new() { Line("Cà phê sữa đá", 1, "S"), Line("Bánh croissant", 1) }),
            Make(demo, TimeSpan.FromDays(1), OrderStatus.Completed,
                new() { Line("Sinh tố bơ", 1, "S") }),

            // Đơn của các khách khác để chủ quán có dữ liệu quản lý và thống kê.
            Make(khachA, TimeSpan.FromDays(3), OrderStatus.Completed,
                new() { Line("Trà đào cam sả", 2, "M"), Line("Bánh tiramisu", 1) },
                FulfillmentTypes.Delivery, address: "12 Nguyễn Huệ, Quận 1, TP.HCM",
                rating: 5, review: "Trà rất ngon, giao nhanh", reply: "Cảm ơn bạn đã ủng hộ quán!"),
            Make(khachB, TimeSpan.FromHours(5), OrderStatus.Completed,
                new() { Line("Cà phê đen đá", 1, "L"), Line("Cappuccino", 1, "M") },
                rating: 4, review: "Hơi lâu một chút"),
            Make(khachA, TimeSpan.FromHours(3), OrderStatus.Completed,
                new() { Line("Sinh tố dâu", 1, "M") }),
            Make(khachB, TimeSpan.FromMinutes(3), OrderStatus.Pending,
                new() { Line("Bạc xỉu", 2, "S"), Line("Bánh croissant", 1) },
                table: "7"));

        await db.SaveChangesAsync();
    }
}
