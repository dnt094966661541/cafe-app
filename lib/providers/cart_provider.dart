import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import '../utils.dart';

/// Giỏ hàng. Lưu trên máy riêng cho từng tài khoản, và tự đồng bộ với thực đơn
/// của máy chủ (món hết hàng bị bỏ, giá đổi thì cập nhật).
class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];
  Coupon? _coupon;
  int? _voucherId; // khác null nếu mã đang áp dụng là voucher đổi điểm
  String _phone = '';

  List<Product> _menu = const [];
  bool _menuReady = false;

  List<CartItem> get items => List.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;
  int get count => _items.fold(0, (sum, i) => sum + i.quantity);
  int get subtotal => _items.fold(0, (sum, i) => sum + i.lineTotal);

  Coupon? get coupon => _coupon;
  int? get voucherId => _voucherId;

  /// Số tiền được giảm (0 nếu chưa đủ điều kiện của mã).
  int get discount {
    final c = _coupon;
    if (c == null) return 0;
    final d = c.discountFor(subtotal);
    return d > subtotal ? subtotal : d;
  }

  bool get couponActive => _coupon != null && discount > 0;
  int get total => subtotal - discount;

  // ===== Lưu giỏ theo tài khoản =====

  /// Gọi khi đổi tài khoản (từ ProxyProvider trong main.dart).
  Future<void> setUser(String phone) async {
    if (phone == _phone) return;
    _phone = phone;
    _items.clear();
    _coupon = null;
    _voucherId = null;
    if (phone.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    if (_phone != phone) return; // đã đổi tài khoản khác trong lúc chờ
    final raw = prefs.getString('cart_$phone');
    if (raw != null) _restore(raw);
    _pruneToMenu();
    notifyListeners();
  }

  /// Gọi mỗi khi thực đơn thay đổi (từ ProxyProvider trong main.dart).
  void syncMenu(List<Product> products, bool ready) {
    _menu = products;
    _menuReady = ready;
    if (_pruneToMenu()) {
      // Đang trong lúc dựng giao diện nên báo thay đổi ở lượt kế tiếp.
      Future.microtask(() {
        notifyListeners();
        _save();
      });
    }
  }

  /// Bỏ món đã hết hàng/xóa, cập nhật giá mới. Trả về true nếu có thay đổi.
  bool _pruneToMenu() {
    if (!_menuReady || _items.isEmpty) return false;

    var changed = false;
    for (var i = _items.length - 1; i >= 0; i--) {
      final item = _items[i];
      final matches = _menu.where((p) => p.id == item.product.id);
      final current = matches.isEmpty ? null : matches.first;

      if (current == null || !current.available) {
        _items.removeAt(i);
        changed = true;
      } else if (current.price != item.product.price ||
          current.name != item.product.name ||
          current.icon != item.product.icon ||
          current.categoryId != item.product.categoryId) {
        _items[i] = CartItem(
          current,
          size: current.hasSize ? (item.size ?? 'S') : null,
          note: item.note,
          quantity: item.quantity,
        );
        changed = true;
      }
    }
    return changed;
  }

  void _restore(String raw) {
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      for (final e in list) {
        final m = e as Map<String, dynamic>;
        final product = Product.fromJson(m['product'] as Map<String, dynamic>);
        final qty = ((m['q'] as num?) ?? 1).toInt();

        _items.add(
          CartItem(
            product,
            size: product.hasSize ? ((m['s'] as String?) ?? 'S') : null,
            note: (m['n'] as String?) ?? '',
            quantity: min(CartItem.maxQuantity, max(1, qty)),
          ),
        );
      }
    } catch (_) {
      _items.clear(); // dữ liệu lưu bị hỏng thì bỏ qua
    }
  }

  Future<void> _save() async {
    final phone = _phone;
    if (phone.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    if (_items.isEmpty) {
      await prefs.remove('cart_$phone');
    } else {
      final data = _items
          .map(
            (i) => <String, Object?>{
              'product': i.product.toJson(),
              's': i.size,
              'n': i.note,
              'q': i.quantity,
            },
          )
          .toList();
      await prefs.setString('cart_$phone', jsonEncode(data));
    }
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  // ===== Thao tác trên giỏ =====

  void add(
    Product product, {
    String? size,
    String note = '',
    int quantity = 1,
  }) {
    addItem(CartItem(product, size: size, note: note, quantity: quantity));
  }

  /// Thêm một dòng vào giỏ; trùng món + size + ghi chú thì cộng dồn số lượng
  /// (tối đa CartItem.maxQuantity mỗi dòng).
  void addItem(CartItem item) {
    final index = _items.indexWhere((i) => i.sameAs(item));
    if (index >= 0) {
      final merged = _items[index].quantity + item.quantity;
      _items[index].quantity = min(CartItem.maxQuantity, merged);
    } else {
      final c = item.copy();
      c.quantity = min(CartItem.maxQuantity, c.quantity);
      _items.add(c);
    }
    _changed();
  }

  void increase(CartItem item) {
    if (item.quantity >= CartItem.maxQuantity) return;
    item.quantity++;
    _changed();
  }

  void decrease(CartItem item) {
    if (item.quantity > 1) {
      item.quantity--;
    } else {
      _items.remove(item);
    }
    _changed();
  }

  // ===== Mã giảm giá và voucher =====

  /// [active] là danh sách mã đang bật (lấy từ CouponsProvider).
  /// Trả về null nếu áp dụng được, ngược lại trả về thông báo lỗi.
  /// Máy chủ sẽ kiểm tra lại một lần nữa khi đặt hàng.
  String? applyCoupon(String code, List<Coupon> active) {
    final input = code.trim().toUpperCase();
    if (input.isEmpty) return 'Vui lòng nhập mã giảm giá';

    final found = active.where((c) => c.code == input);
    if (found.isEmpty) return 'Mã giảm giá không tồn tại';

    final c = found.first;
    if (subtotal < c.minSubtotal) {
      return 'Đơn hàng cần tối thiểu ${formatMoney(c.minSubtotal)}';
    }
    _coupon = c;
    _voucherId = null;
    notifyListeners();
    return null;
  }

  /// Áp dụng voucher đổi điểm. Trả về null nếu thành công.
  String? applyVoucher(Voucher v) {
    if (v.used) return 'Voucher này đã được sử dụng';
    if (subtotal < voucherMinSubtotal) {
      return 'Đơn hàng cần tối thiểu ${formatMoney(voucherMinSubtotal)}';
    }
    _coupon = v.toCoupon();
    _voucherId = v.id;
    notifyListeners();
    return null;
  }

  void removeCoupon() {
    _coupon = null;
    _voucherId = null;
    notifyListeners();
  }

  /// Xóa giỏ (sau khi đặt hàng). Giỏ đã lưu của tài khoản cũng bị xóa.
  void clear() {
    _items.clear();
    _coupon = null;
    _voucherId = null;
    _changed();
  }
}
