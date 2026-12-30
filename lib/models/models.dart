import '../utils.dart';

class Category {
  const Category(this.id, this.name);

  final int id;
  final String name;

  factory Category.fromJson(Map<String, dynamic> j) =>
      Category((j['id'] as num).toInt(), j['name'] as String? ?? '');
}

class Product {
  const Product({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.description,
    required this.price,
    required this.icon,
    this.available = true,
    this.sold = 0,
  });

  final int id;
  final int categoryId;
  final String name;
  final String description;
  final int price;
  final String icon;
  final bool available; // false = tạm hết hàng (khách không nhìn thấy)
  final int sold; // số phần đã bán (đơn đã hoàn thành)

  String get priceText => formatMoney(price);

  /// Đồ uống (nhóm 1-3) có chọn size, bánh (nhóm 4) thì không.
  bool get hasSize => categoryId != 4;

  factory Product.fromJson(Map<String, dynamic> j) => Product(
    id: (j['id'] as num).toInt(),
    categoryId: (j['categoryId'] as num).toInt(),
    name: j['name'] as String? ?? '',
    description: j['description'] as String? ?? '',
    price: (j['price'] as num).toInt(),
    icon: j['icon'] as String? ?? '',
    available: j['available'] as bool? ?? true,
    sold: (j['sold'] as num?)?.toInt() ?? 0,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'categoryId': categoryId,
    'name': name,
    'description': description,
    'price': price,
    'icon': icon,
    'available': available,
    'sold': sold,
  };
}

/// Phụ thu theo size.
const Map<String, int> sizeExtras = {'S': 0, 'M': 5000, 'L': 10000};

int sizeExtra(String? size) => size == null ? 0 : (sizeExtras[size] ?? 0);

class CartItem {
  CartItem(this.product, {this.size, this.note = '', this.quantity = 1});

  /// Số lượng tối đa của mỗi dòng trong giỏ.
  static const int maxQuantity = 20;

  final Product product;
  final String? size;
  final String note;
  int quantity;

  int get unitPrice => product.price + sizeExtra(size);
  int get lineTotal => unitPrice * quantity;
  String get lineTotalText => formatMoney(lineTotal);
  String get title => size == null ? product.name : '${product.name} ($size)';

  /// Cùng món, cùng size, cùng ghi chú thì gộp chung một dòng.
  bool sameAs(CartItem other) =>
      product.id == other.product.id &&
      size == other.size &&
      note == other.note;

  CartItem copy() =>
      CartItem(product, size: size, note: note, quantity: quantity);

  /// Một dòng món trong đơn hàng do máy chủ trả về
  /// (giá được giữ đúng như lúc đặt hàng).
  factory CartItem.fromOrderJson(Map<String, dynamic> j) {
    final product = Product(
      id: (j['productId'] as num).toInt(),
      categoryId: (j['categoryId'] as num).toInt(),
      name: j['productName'] as String? ?? '',
      description: '',
      price: (j['basePrice'] as num).toInt(),
      icon: j['icon'] as String? ?? '',
    );
    return CartItem(
      product,
      size: j['size'] as String?,
      note: j['note'] as String? ?? '',
      quantity: (j['quantity'] as num).toInt(),
    );
  }
}

class Coupon {
  const Coupon(
    this.code,
    this.description, {
    this.minSubtotal = 0,
    this.percent = 0,
    this.amount = 0,
    this.maxDiscount = 0,
    this.active = true,
  });

  final String code;
  final String description;
  final int minSubtotal; // đơn tối thiểu để được áp dụng
  final int percent; // giảm theo %
  final int amount; // hoặc giảm số tiền cố định
  final int maxDiscount; // giảm tối đa (chỉ dùng cho %), 0 = không giới hạn
  final bool active; // chủ quán có thể tắt mã

  int discountFor(int subtotal) {
    if (subtotal < minSubtotal) return 0;
    if (percent > 0) {
      final d = subtotal * percent ~/ 100;
      return (maxDiscount > 0 && d > maxDiscount) ? maxDiscount : d;
    }
    return amount;
  }

  factory Coupon.fromJson(Map<String, dynamic> j) => Coupon(
    j['code'] as String? ?? '',
    j['description'] as String? ?? '',
    minSubtotal: (j['minSubtotal'] as num?)?.toInt() ?? 0,
    percent: (j['percent'] as num?)?.toInt() ?? 0,
    amount: (j['amount'] as num?)?.toInt() ?? 0,
    maxDiscount: (j['maxDiscount'] as num?)?.toInt() ?? 0,
    active: j['active'] as bool? ?? true,
  );
}

// ===== Đổi điểm lấy voucher =====

/// Đơn tối thiểu để dùng voucher đổi điểm.
const int voucherMinSubtotal = 50000;

class RewardOption {
  const RewardOption(this.points, this.amount);

  final int points; // số điểm cần đổi
  final int amount; // số tiền được giảm
}

const List<RewardOption> rewardOptions = [
  RewardOption(10, 10000),
  RewardOption(20, 25000),
  RewardOption(40, 60000),
];

class Voucher {
  Voucher(this.id, this.amount);

  final int id;
  final int amount;
  bool used = false;

  String get label => 'Voucher giảm ${formatMoney(amount)}';

  /// Voucher hoạt động như một mã giảm giá cố định.
  Coupon toCoupon() =>
      Coupon('VC$id', label, minSubtotal: voucherMinSubtotal, amount: amount);

  factory Voucher.fromJson(Map<String, dynamic> j) =>
      Voucher((j['id'] as num).toInt(), (j['amount'] as num).toInt())
        ..used = j['used'] as bool? ?? false;
}

// ===== Hình thức nhận món =====

/// Hẹn nhận/giao sau bao nhiêu phút (0 = ngay).
const List<int> pickupOptions = [0, 15, 30, 45, 60];

const int deliveryFee = 15000;
const int freeDeliveryFrom = 150000;

/// Phí giao hàng tính trên số tiền sau khi đã giảm giá.
int deliveryFeeFor(int amountAfterDiscount) =>
    amountAfterDiscount >= freeDeliveryFrom ? 0 : deliveryFee;

enum FulfillmentType { dineIn, takeaway, delivery }

enum PaymentMethod { cash, qr }

String paymentMethodLabel(
  PaymentMethod method, {
  bool dineIn = true,
}) {
  if (method == PaymentMethod.qr) return 'Chuyển khoản QR';
  return dineIn ? 'Tiền mặt tại bàn' : 'Tiền mặt khi nhận';
}

class Fulfillment {
  const Fulfillment(this.type, {this.table = '', this.address = ''});

  final FulfillmentType type;
  final String table; // số bàn (tại quán)
  final String address; // địa chỉ (giao hàng)

  bool get isDelivery => type == FulfillmentType.delivery;

  String get label {
    switch (type) {
      case FulfillmentType.takeaway:
        return 'Mang đi';
      case FulfillmentType.delivery:
        return 'Giao hàng';
      case FulfillmentType.dineIn:
        return table.isEmpty ? 'Tại quán' : 'Tại quán - bàn $table';
    }
  }
}

class Order {
  Order({
    required this.id,
    required this.ownerPhone,
    required this.createdAt,
    required this.total,
    required this.status,
    required this.summary,
    this.discount = 0,
    this.shippingFee = 0,
    this.items = const [],
    this.fulfillment = const Fulfillment(FulfillmentType.dineIn),
    this.note = '',
    this.rating = 0,
    this.review = '',
    this.pickupAt,
    this.cancelReason = '',
    this.ownerReply = '',
    this.paymentMethod = PaymentMethod.cash,
    this.paymentStatus = 'Chưa thanh toán',
  });

  final int id;
  final String ownerPhone; // số điện thoại của khách đặt đơn
  final DateTime createdAt;
  final int total; // đã gồm phí giao hàng, đã trừ giảm giá
  final int discount;
  final int shippingFee;
  String status; // Chờ xác nhận | Đang pha chế | Hoàn thành | Đã hủy
  final String summary;
  final List<CartItem> items;
  final Fulfillment fulfillment;
  final String note;
  int rating; // 0 = chưa đánh giá
  String review;
  final DateTime? pickupAt; // giờ hẹn nhận/giao, null = ngay
  final String cancelReason; // lý do đơn bị hủy
  final String ownerReply; // phản hồi của quán cho đánh giá
  final PaymentMethod paymentMethod;
  final String paymentStatus; // Chưa thanh toán | Đã thanh toán

  bool get isPaid => paymentStatus == 'Đã thanh toán';
  String get paymentLabel => paymentMethodLabel(
    paymentMethod,
    dineIn: fulfillment.type == FulfillmentType.dineIn,
  );

  /// "Nhận lúc 14:30" hoặc "Giao lúc 14:30"; rỗng nếu không hẹn giờ.
  String get pickupText {
    final t = pickupAt;
    if (t == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${fulfillment.isDelivery ? 'Giao' : 'Nhận'} lúc ${two(t.hour)}:${two(t.minute)}';
  }

  String get code => '#${id.toString().padLeft(3, '0')}';
  String get totalText => formatMoney(total);

  /// Tạm tính (trước giảm giá và phí giao hàng).
  int get subtotal => total - shippingFee + discount;

  bool get canCancel => status == 'Chờ xác nhận';
  bool get canReview => status == 'Hoàn thành' && rating == 0;

  /// 0 chờ xác nhận, 1 đang pha chế, 2 hoàn thành, -1 đã hủy.
  int get stage {
    switch (status) {
      case 'Chờ xác nhận':
        return 0;
      case 'Đang pha chế':
        return 1;
      case 'Hoàn thành':
        return 2;
      default:
        return -1;
    }
  }

  /// 10.000đ = 1 điểm, chỉ tính đơn đã hoàn thành.
  int get points => status == 'Hoàn thành' ? total ~/ 10000 : 0;

  String get timeText {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(createdAt.hour)}:${two(createdAt.minute)} '
        '${two(createdAt.day)}/${two(createdAt.month)}/${createdAt.year}';
  }

  factory Order.fromJson(Map<String, dynamic> j) {
    final f =
        (j['fulfillment'] as Map<String, dynamic>?) ??
        const <String, dynamic>{};
    final type = FulfillmentType.values.firstWhere(
      (t) => t.name == f['type'],
      orElse: () => FulfillmentType.dineIn,
    );
    final rawItems = (j['items'] as List<dynamic>?) ?? const <dynamic>[];

    return Order(
      id: (j['id'] as num).toInt(),
      ownerPhone: j['customerPhone'] as String? ?? '',
      createdAt: DateTime.parse(j['createdAt'] as String).toLocal(),
      total: (j['total'] as num).toInt(),
      discount: (j['discount'] as num?)?.toInt() ?? 0,
      shippingFee: (j['shippingFee'] as num?)?.toInt() ?? 0,
      status: j['status'] as String? ?? 'Chờ xác nhận',
      summary: j['summary'] as String? ?? '',
      items: rawItems
          .map((e) => CartItem.fromOrderJson(e as Map<String, dynamic>))
          .toList(),
      fulfillment: Fulfillment(
        type,
        table: f['tableNo'] as String? ?? '',
        address: f['address'] as String? ?? '',
      ),
      note: j['note'] as String? ?? '',
      rating: (j['rating'] as num?)?.toInt() ?? 0,
      review: j['review'] as String? ?? '',
      pickupAt: j['pickupAt'] == null
          ? null
          : DateTime.parse(j['pickupAt'] as String).toLocal(),
      cancelReason: j['cancelReason'] as String? ?? '',
      ownerReply: j['ownerReply'] as String? ?? '',
      paymentMethod: j['paymentMethod'] == 'qr'
          ? PaymentMethod.qr
          : PaymentMethod.cash,
      paymentStatus: j['paymentStatus'] as String? ?? 'Chưa thanh toán',
    );
  }
}

/// Hạng thành viên theo tổng điểm đã tích lũy.
class Tier {
  const Tier(this.name, this.minPoints);

  final String name;
  final int minPoints;
}

const List<Tier> tiers = [Tier('Đồng', 0), Tier('Bạc', 20), Tier('Vàng', 50)];

Tier tierFor(int points) => tiers.lastWhere((t) => points >= t.minPoints);

/// Hạng kế tiếp, null nếu đã ở hạng cao nhất.
Tier? nextTier(int points) {
  for (final t in tiers) {
    if (points < t.minPoints) return t;
  }
  return null;
}

/// Một thông báo trong trung tâm thông báo.
class AppNotice {
  AppNotice(this.id, this.message, this.time, {this.read = false});

  final int id;
  final String message;
  final DateTime time;
  bool read;

  factory AppNotice.fromApi(Map<String, dynamic> j) => AppNotice(
    (j['id'] as num).toInt(),
    j['message'] as String? ?? '',
    DateTime.parse(j['createdAt'] as String).toLocal(),
    read: j['read'] as bool? ?? false,
  );
}
