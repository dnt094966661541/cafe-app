using CafeApp.Api.Services;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Storage.ValueConversion;

namespace CafeApp.Api.Data;

/// <summary>Mọi DateTime lưu và đọc ra đều là giờ UTC.</summary>
public class UtcDateTimeConverter : ValueConverter<DateTime, DateTime>
{
    public UtcDateTimeConverter()
        : base(v => v, v => DateTime.SpecifyKind(v, DateTimeKind.Utc))
    {
    }
}

public class AppDbContext : DbContext
{
    private readonly PushService _push;

    public AppDbContext(DbContextOptions<AppDbContext> options, PushService push)
        : base(options)
    {
        _push = push;
    }

    public DbSet<User> Users => Set<User>();
    public DbSet<Category> Categories => Set<Category>();
    public DbSet<Product> Products => Set<Product>();
    public DbSet<Coupon> Coupons => Set<Coupon>();
    public DbSet<Order> Orders => Set<Order>();
    public DbSet<OrderItem> OrderItems => Set<OrderItem>();
    public DbSet<Voucher> Vouchers => Set<Voucher>();
    public DbSet<Notification> Notifications => Set<Notification>();
    public DbSet<Favorite> Favorites => Set<Favorite>();
    public DbSet<DeviceToken> DeviceTokens => Set<DeviceToken>();

    protected override void ConfigureConventions(ModelConfigurationBuilder builder)
    {
        builder.Properties<DateTime>().HaveConversion<UtcDateTimeConverter>();
    }

    protected override void OnModelCreating(ModelBuilder b)
    {
        b.Entity<User>(e =>
        {
            e.Property(x => x.Phone).HasMaxLength(15).IsRequired();
            e.HasIndex(x => x.Phone).IsUnique();
            e.Property(x => x.FullName).HasMaxLength(60);
            e.Property(x => x.Role).HasMaxLength(20);
            e.Property(x => x.PasswordHash).HasMaxLength(200);
        });

        b.Entity<Category>(e =>
        {
            e.Property(x => x.Name).HasMaxLength(40);
        });

        b.Entity<Product>(e =>
        {
            e.Property(x => x.Name).HasMaxLength(60);
            e.Property(x => x.Description).HasMaxLength(100);
            e.Property(x => x.Icon).HasMaxLength(16);
            e.HasOne(x => x.Category).WithMany().HasForeignKey(x => x.CategoryId);
        });

        b.Entity<Coupon>(e =>
        {
            e.Property(x => x.Code).HasMaxLength(20).IsRequired();
            e.HasIndex(x => x.Code).IsUnique();
            e.Property(x => x.Description).HasMaxLength(200);
        });

        b.Entity<Order>(e =>
        {
            e.Property(x => x.Status).HasMaxLength(20);
            e.Property(x => x.Summary).HasMaxLength(1000);
            e.Property(x => x.FulfillmentType).HasMaxLength(12);
            e.Property(x => x.TableNo).HasMaxLength(4);
            e.Property(x => x.Address).HasMaxLength(200);
            e.Property(x => x.Note).HasMaxLength(200);
            e.Property(x => x.Review).HasMaxLength(200);
            e.Property(x => x.CancelReason).HasMaxLength(100);
            e.Property(x => x.OwnerReply).HasMaxLength(300);
            e.Property(x => x.PaymentMethod).HasMaxLength(16);
            e.Property(x => x.PaymentStatus).HasMaxLength(32);
            e.HasIndex(x => x.UserId);
            e.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId);
            e.HasMany(x => x.Items).WithOne().HasForeignKey(i => i.OrderId);
        });

        b.Entity<OrderItem>(e =>
        {
            e.Property(x => x.ProductName).HasMaxLength(60);
            e.Property(x => x.Icon).HasMaxLength(16);
            e.Property(x => x.Size).HasMaxLength(2);
            e.Property(x => x.Note).HasMaxLength(100);
        });

        b.Entity<Notification>(e =>
        {
            e.Property(x => x.Message).HasMaxLength(300);
            e.HasIndex(x => x.UserId);
        });

        b.Entity<Favorite>().HasKey(x => new { x.UserId, x.ProductId });

        b.Entity<DeviceToken>(e =>
        {
            e.Property(x => x.Token).HasMaxLength(300).IsRequired();
            e.HasIndex(x => x.Token).IsUnique();
            e.HasIndex(x => x.UserId);
        });
    }

    /// <summary>
    /// Mỗi thông báo mới được lưu thành công thì gửi luôn thông báo đẩy tới điện thoại của người nhận.
    /// Nhờ vậy mọi chỗ tạo thông báo trong server (đơn mới, đổi trạng thái, phản hồi...) đều tự có push.
    /// </summary>
    public override async Task<int> SaveChangesAsync(
        bool acceptAllChangesOnSuccess, CancellationToken cancellationToken = default)
    {
        var added = ChangeTracker.Entries<Notification>()
            .Where(e => e.State == EntityState.Added)
            .Select(e => (e.Entity.UserId, e.Entity.Message))
            .ToList();

        var result = await base.SaveChangesAsync(acceptAllChangesOnSuccess, cancellationToken);

        if (added.Count > 0) _push.Enqueue(added);
        return result;
    }
}
