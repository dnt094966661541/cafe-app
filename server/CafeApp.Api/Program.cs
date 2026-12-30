using System.Text;
using CafeApp.Api.Data;
using CafeApp.Api.Endpoints;
using CafeApp.Api.Services;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;

var builder = WebApplication.CreateBuilder(args);

// ===== Cơ sở dữ liệu =====
var connectionString = builder.Configuration.GetConnectionString("Default")
    ?? throw new InvalidOperationException("Thiếu ConnectionStrings:Default trong appsettings.json");
var provider = builder.Configuration["Database:Provider"] ?? "SqlServer";

builder.Services.AddDbContext<AppDbContext>(options =>
{
    if (provider.Equals("Sqlite", StringComparison.OrdinalIgnoreCase))
        options.UseSqlite(connectionString);
    else
        options.UseSqlServer(connectionString);
});

// ===== Xác thực JWT =====
var jwt = builder.Configuration.GetSection("Jwt");
var secret = jwt["Key"] ?? throw new InvalidOperationException("Thiếu Jwt:Key trong appsettings.json");

builder.Services
    .AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.MapInboundClaims = false; // giữ nguyên tên claim: sub, role, phone
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidIssuer = jwt["Issuer"],
            ValidateAudience = true,
            ValidAudience = jwt["Audience"],
            ValidateIssuerSigningKey = true,
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(secret)),
            ValidateLifetime = true,
            ClockSkew = TimeSpan.FromMinutes(1),
            RoleClaimType = "role",
            NameClaimType = "sub",
        };
    });
builder.Services.AddAuthorization();

// ===== Dịch vụ =====
builder.Services.AddSingleton<TokenService>();
builder.Services.AddSingleton<RuntimeState>();
builder.Services.AddSingleton<PushService>();
builder.Services.AddHostedService<AutoProcessService>();

var app = builder.Build();

// Tạo cơ sở dữ liệu (nếu chưa có) và nạp dữ liệu mẫu.
using (var scope = app.Services.CreateScope())
{
    var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
    // Đặt Database:RecreateOnStart = true trong appsettings.json để xóa và tạo lại
    // cơ sở dữ liệu (cần khi cấu trúc bảng thay đổi). Nhớ đặt lại false sau đó.
    var recreate = builder.Configuration["Database:RecreateOnStart"];
    if (string.Equals(recreate, "true", StringComparison.OrdinalIgnoreCase))
        db.Database.EnsureDeleted();

    db.Database.EnsureCreated();
    // Bổ sung cột thanh toán cho database cũ nếu chưa có (không làm mất dữ liệu hiện tại).
    if (provider.Equals("Sqlite", StringComparison.OrdinalIgnoreCase))
    {
        try { await db.Database.ExecuteSqlRawAsync("ALTER TABLE Orders ADD COLUMN PaymentMethod TEXT NOT NULL DEFAULT 'cash'"); } catch { }
        try { await db.Database.ExecuteSqlRawAsync("ALTER TABLE Orders ADD COLUMN PaymentStatus TEXT NOT NULL DEFAULT 'Chưa thanh toán'"); } catch { }
    }
    else
    {
        await db.Database.ExecuteSqlRawAsync(
            "IF COL_LENGTH('Orders', 'PaymentMethod') IS NULL ALTER TABLE Orders ADD PaymentMethod nvarchar(16) NOT NULL DEFAULT 'cash'");
        await db.Database.ExecuteSqlRawAsync(
            "IF COL_LENGTH('Orders', 'PaymentStatus') IS NULL ALTER TABLE Orders ADD PaymentStatus nvarchar(32) NOT NULL DEFAULT N'Chưa thanh toán'");
    }
    await Seed.RunAsync(db);
}

app.UseAuthentication();
app.UseAuthorization();

app.MapGet("/", () => Results.Ok(new { name = "CafeApp.Api", status = "running" }));
app.MapAuth();
app.MapMenu();
app.MapOrders();
app.MapUserData();
app.MapAdmin();

app.Run();
