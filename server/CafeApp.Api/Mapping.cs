using CafeApp.Api.Data;

namespace CafeApp.Api;

public static class Mapping
{
    public static OrderDto ToDto(Order o, string customerPhone) => new(
        o.Id,
        customerPhone,
        o.CreatedAt,
        o.Total,
        o.Discount,
        o.ShippingFee,
        o.Status,
        o.Summary,
        new FulfillmentDto(o.FulfillmentType, o.TableNo, o.Address),
        o.Note,
        o.Rating,
        o.Review,
        o.Items
            .OrderBy(i => i.Id)
            .Select(i => new OrderItemDto(
                i.ProductId, i.ProductName, i.CategoryId, i.Icon,
                i.BasePrice, i.Size, i.Note, i.Quantity))
            .ToList(),
        o.PickupAt,
        o.CancelReason,
        o.OwnerReply,
        o.PaymentMethod,
        o.PaymentStatus);

    public static ProductDto ToDto(Product p, int sold = 0) =>
        new(p.Id, p.CategoryId, p.Name, p.Description, p.Price, p.Icon, p.Available, sold);

    public static CouponDto ToDto(Coupon c) =>
        new(c.Code, c.Description, c.MinSubtotal, c.Percent, c.Amount, c.MaxDiscount, c.Active);
}
