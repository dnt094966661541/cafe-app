using System.Globalization;
using System.Text;
using System.Text.RegularExpressions;
using CafeApp.Api.Data;

namespace CafeApp.Api.Services;

/// <summary>Quy tắc tính tiền. Giữ giống hệt phía ứng dụng để số liệu khớp nhau.</summary>
public static class Pricing
{
    public static readonly IReadOnlyDictionary<string, int> SizeExtras =
        new Dictionary<string, int> { { "S", 0 }, { "M", 5000 }, { "L", 10000 } };

    /// <summary>Nhóm "Bánh" không có size.</summary>
    public const int NoSizeCategoryId = 4;

    public const int MaxQuantity = 20;

    /// <summary>Hẹn nhận/giao sau bao nhiêu phút (0 = ngay).</summary>
    public static readonly int[] PickupOptions = { 0, 15, 30, 45, 60 };

    public const int MaxReasonLength = 100;
    public const int VoucherMinSubtotal = 50000;
    public const int DeliveryFee = 15000;
    public const int FreeDeliveryFrom = 150000;

    /// <summary>10.000đ = 1 điểm.</summary>
    public const int PointUnit = 10000;

    /// <summary>Số điểm cần đổi -> số tiền voucher.</summary>
    public static readonly IReadOnlyDictionary<int, int> RewardOptions =
        new Dictionary<int, int> { { 10, 10000 }, { 20, 25000 }, { 40, 60000 } };

    public static int SizeExtra(string? size) =>
        size != null && SizeExtras.TryGetValue(size, out var extra) ? extra : 0;

    public static int LineTotal(OrderItem i) =>
        (i.BasePrice + SizeExtra(i.Size)) * i.Quantity;

    public static int CouponDiscount(Coupon c, int subtotal)
    {
        if (subtotal < c.MinSubtotal) return 0;
        if (c.Percent > 0)
        {
            var d = subtotal * c.Percent / 100;
            return (c.MaxDiscount > 0 && d > c.MaxDiscount) ? c.MaxDiscount : d;
        }
        return c.Amount;
    }

    /// <summary>Phí giao hàng tính trên số tiền sau khi đã giảm giá.</summary>
    public static int ShippingFee(int amountAfterDiscount) =>
        amountAfterDiscount >= FreeDeliveryFrom ? 0 : DeliveryFee;

    public static int Points(Order o) =>
        o.Status == OrderStatus.Completed ? o.Total / PointUnit : 0;

    /// <summary>25000 -> "25.000đ"</summary>
    public static string Money(int value) =>
        value.ToString("#,##0", CultureInfo.InvariantCulture).Replace(',', '.') + "đ";

    public static string Describe(OrderItem i)
    {
        var title = i.Size == null ? i.ProductName : $"{i.ProductName} ({i.Size})";
        var text = $"{i.Quantity}x {title}";
        return string.IsNullOrEmpty(i.Note) ? text : $"{text} [{i.Note}]";
    }

    public static string DefaultIcon(int categoryId) => categoryId switch
    {
        1 => "☕",
        2 => "🍵",
        3 => "🥤",
        4 => "🍰",
        _ => "🍽️",
    };
}

public static class Phones
{
    private static readonly Regex Separators = new(@"[\s.\-]");
    private static readonly Regex Valid = new(@"^0\d{9}$");

    /// <summary>Bỏ dấu cách, chấm, gạch ngang; đổi +84 thành 0.</summary>
    public static string Normalize(string? input)
    {
        var s = Separators.Replace(input ?? "", "");
        if (s.StartsWith("+84")) s = "0" + s.Substring(3);
        return s;
    }

    public static bool IsValid(string phone) => Valid.IsMatch(phone);

    /// <summary>0901234567 -> 090****567</summary>
    public static string Mask(string phone) =>
        phone.Length < 6 ? phone : phone.Substring(0, 3) + "****" + phone.Substring(phone.Length - 3);
}

public static class Text
{
    /// <summary>Bỏ dấu tiếng Việt và đổi về chữ thường: "Cà phê" -> "ca phe".</summary>
    public static string Fold(string input)
    {
        var decomposed = input.Normalize(NormalizationForm.FormD);
        var sb = new StringBuilder();
        foreach (var c in decomposed)
        {
            if (CharUnicodeInfo.GetUnicodeCategory(c) != UnicodeCategory.NonSpacingMark)
                sb.Append(c);
        }
        return sb.ToString()
            .Replace('đ', 'd')
            .Replace('Đ', 'D')
            .ToLowerInvariant();
    }
}
