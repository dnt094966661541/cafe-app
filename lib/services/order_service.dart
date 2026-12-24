import '../models/models.dart';

abstract class OrderService {
  List<Order> getOrders();
  Order placeOrder(List<CartItem> items, String note);
}

/// Đơn hàng GIẢ LẬP lưu trong bộ nhớ. Tuần sau thay bằng gọi API.
class MockOrderService implements OrderService {
  final List<Order> _orders = [
    Order(
      id: 1,
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
      total: 59000,
      status: 'Hoàn thành',
      summary: '1x Cà phê sữa đá, 1x Bánh croissant',
    ),
    Order(
      id: 2,
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
      total: 45000,
      status: 'Hoàn thành',
      summary: '1x Sinh tố bơ',
    ),
  ];

  @override
  List<Order> getOrders() {
    final list = List<Order>.of(_orders);
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Order placeOrder(List<CartItem> items, String note) {
    var summary =
        items.map((i) => '${i.quantity}x ${i.product.name}').join(', ');
    if (note.trim().isNotEmpty) {
      summary += ' (Ghi chú: ${note.trim()})';
    }
    final total = items.fold<int>(0, (sum, i) => sum + i.lineTotal);
    final order = Order(
      id: _orders.length + 1,
      createdAt: DateTime.now(),
      total: total,
      status: 'Chờ xác nhận',
      summary: summary,
    );
    _orders.add(order);
    return order;
  }
}