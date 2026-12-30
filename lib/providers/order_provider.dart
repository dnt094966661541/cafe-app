import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/api_client.dart';

/// Đơn hàng. Khách thấy đơn của mình, chủ quán thấy đơn của mọi khách.
/// Trạng thái đơn do máy chủ quản lý; ứng dụng chỉ hỏi lại định kỳ (xem SyncRunner trong main.dart).
class OrderProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient.instance;

  List<Order> _orders = [];
  String _phone = '';
  bool _owner = false;
  String _lastRaw = '';

  /// Chế độ tự xử lý đơn của máy chủ (chỉ chủ quán đọc và đổi được).
  bool autoProcess = true;

  /// Gọi khi đổi tài khoản (từ ProxyProvider trong main.dart).
  void setUser(String phone, bool isOwner) {
    if (phone == _phone && isOwner == _owner) return;
    _phone = phone;
    _owner = isOwner;
    _orders = [];
    _lastRaw = '';
    autoProcess = true;
    if (phone.isNotEmpty) refresh();
  }

  /// Đơn của khách đang đăng nhập, mới nhất ở đầu.
  List<Order> get orders => _owner ? const [] : List.unmodifiable(_orders);

  /// Đơn của mọi khách (dành cho chủ quán).
  List<Order> get allOrders => _owner ? List.unmodifiable(_orders) : const [];

  int get pendingCount =>
      allOrders.where((o) => o.status == 'Chờ xác nhận').length;

  /// Tổng điểm đã tích lũy (dùng xét hạng thành viên).
  int get points => orders.fold(0, (sum, o) => sum + o.points);

  /// Địa chỉ của đơn giao hàng gần nhất, rỗng nếu chưa có.
  String get lastDeliveryAddress {
    for (final o in orders) {
      if (o.fulfillment.isDelivery && o.fulfillment.address.isNotEmpty) {
        return o.fulfillment.address;
      }
    }
    return '';
  }

  Future<void> refresh() async {
    final phone = _phone;
    final owner = _owner;
    if (phone.isEmpty) return;

    try {
      final data = await _api.get(owner ? '/api/admin/orders' : '/api/orders');
      dynamic settings;
      if (owner) settings = await _api.get('/api/admin/settings');
      if (_phone != phone) return; // đã đổi tài khoản trong lúc chờ

      var changed = false;

      final raw = jsonEncode(data);
      if (raw != _lastRaw) {
        _lastRaw = raw;
        _orders = (data as List<dynamic>)
            .map((e) => Order.fromJson(e as Map<String, dynamic>))
            .toList();
        changed = true;
      }

      if (settings is Map<String, dynamic>) {
        final auto = settings['autoProcess'] == true;
        if (auto != autoProcess) {
          autoProcess = auto;
          changed = true;
        }
      }

      if (changed) notifyListeners();
    } on ApiException {
      // giữ dữ liệu cũ, lần sau thử lại
    }
  }

  void _replace(Order order) {
    _orders = _orders.map((o) => o.id == order.id ? order : o).toList();
    _lastRaw = '';
    notifyListeners();
  }

  /// Đặt đơn mới. Trả về [Order] nếu thành công hoặc [error] nếu thất bại.
  /// Máy chủ tự tính lại toàn bộ khoản tiền theo giá hiện hành.
  Future<({Order? order, String? error})> placeOrder({
    required List<CartItem> items,
    required String note,
    required Fulfillment fulfillment,
    PaymentMethod paymentMethod = PaymentMethod.cash,
    String? couponCode,
    int? voucherId,
    int pickupMinutes = 0,
  }) async {
    final body = {
      'items': items
          .map(
            (i) => {
              'productId': i.product.id,
              'size': i.size,
              'note': i.note,
              'quantity': i.quantity,
            },
          )
          .toList(),
      'note': note.trim(),
      'couponCode': couponCode,
      'voucherId': voucherId,
      'pickupMinutes': pickupMinutes,
      'paymentMethod': paymentMethod.name,
      'fulfillment': {
        'type': fulfillment.type.name,
        'tableNo': fulfillment.table,
        'address': fulfillment.address,
      },
    };

    try {
      final data = await _api.post('/api/orders', body);
      final order = Order.fromJson(data as Map<String, dynamic>);
      _orders = [order, ..._orders];
      _lastRaw = '';
      notifyListeners();
      return (order: order, error: null);
    } on ApiException catch (e) {
      return (order: null, error: e.message);
    }
  }

  /// Khách hủy đơn. Trả về null nếu thành công, ngược lại trả về thông báo lỗi.
  Future<String?> cancel(Order order) async {
    try {
      final data = await _api.post('/api/orders/${order.id}/cancel');
      _replace(Order.fromJson(data as Map<String, dynamic>));
      return null;
    } on ApiException catch (e) {
      refresh(); // trạng thái đơn có thể đã đổi, đồng bộ lại
      return e.message;
    }
  }

  /// Chủ quán đổi trạng thái đơn ([reason] là lý do khi hủy). Trả về null nếu thành công.
  Future<String?> setStatus(Order order, String to, {String? reason}) async {
    try {
      final data = await _api.put('/api/admin/orders/${order.id}/status', {
        'status': to,
        'reason': reason,
      });
      _replace(Order.fromJson(data as Map<String, dynamic>));
      return null;
    } on ApiException catch (e) {
      refresh();
      return e.message;
    }
  }

  /// Chủ quán xác nhận đã thu tiền / nhận chuyển khoản QR.
  Future<String?> setPaymentStatus(Order order, bool paid) async {
    try {
      final data = await _api.put('/api/admin/orders/${order.id}/payment', {
        'paid': paid,
      });
      _replace(Order.fromJson(data as Map<String, dynamic>));
      return null;
    } on ApiException catch (e) {
      refresh();
      return e.message;
    }
  }

  /// Chủ quán phản hồi đánh giá của khách. Trả về null nếu thành công.
  Future<String?> reply(Order order, String text) async {
    try {
      final data = await _api.put('/api/admin/orders/${order.id}/reply', {
        'text': text,
      });
      _replace(Order.fromJson(data as Map<String, dynamic>));
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<String?> review(Order order, int stars, String text) async {
    try {
      final data = await _api.post('/api/orders/${order.id}/review', {
        'stars': stars,
        'text': text,
      });
      _replace(Order.fromJson(data as Map<String, dynamic>));
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  /// Chủ quán bật hoặc tắt chế độ tự xử lý đơn.
  Future<void> setAutoProcess(bool value) async {
    final old = autoProcess;
    autoProcess = value;
    notifyListeners();
    try {
      await _api.put('/api/admin/settings', {'autoProcess': value});
    } on ApiException {
      autoProcess = old;
      notifyListeners();
    }
  }
}
