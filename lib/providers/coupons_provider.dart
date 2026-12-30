import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../widgets/toast.dart';

class CouponsProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient.instance;

  List<Coupon> _all = [];
  String _phone = '';
  bool _owner = false;
  String _lastRaw = '';

  /// Khách: chỉ gồm các mã đang bật. Chủ quán: gồm tất cả các mã.
  List<Coupon> get all => List.unmodifiable(_all);
  List<Coupon> get active => _all.where((c) => c.active).toList();

  /// Gọi khi đổi tài khoản (từ ProxyProvider trong main.dart).
  void setUser(String phone, bool isOwner) {
    if (phone == _phone && isOwner == _owner) return;
    _phone = phone;
    _owner = isOwner;
    _all = [];
    _lastRaw = '';
    if (phone.isNotEmpty) refresh();
  }

  Future<void> refresh() async {
    final phone = _phone;
    final owner = _owner;
    if (phone.isEmpty) return;
    try {
      final data = await _api.get(
        owner ? '/api/admin/coupons' : '/api/coupons',
      );
      if (_phone != phone) return;

      final raw = jsonEncode(data);
      if (raw == _lastRaw) return;
      _lastRaw = raw;

      _all = (data as List<dynamic>)
          .map((e) => Coupon.fromJson(e as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } on ApiException {
      // giữ dữ liệu cũ
    }
  }

  /// Thêm mã mới. Trả về null nếu thành công, ngược lại trả về thông báo lỗi.
  Future<String?> add({
    required String code,
    required bool percent,
    required int value,
    int minSubtotal = 0,
    int maxDiscount = 0,
  }) async {
    try {
      await _api.post('/api/admin/coupons', {
        'code': code.trim(),
        'isPercent': percent,
        'value': value,
        'minSubtotal': minSubtotal,
        'maxDiscount': maxDiscount,
      });
      _lastRaw = '';
      await refresh();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<void> setActive(Coupon coupon, bool active) async {
    try {
      await _api.put('/api/admin/coupons/${coupon.code}/active', {
        'active': active,
      });
      _lastRaw = '';
      await refresh();
    } on ApiException catch (e) {
      showNotice(e.message);
    }
  }
}
