import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/api_client.dart';

/// Điểm đã đổi và ví voucher của tài khoản hiện tại (lưu trên máy chủ).
class RewardsProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient.instance;

  String _phone = '';
  int _spent = 0;
  List<Voucher> _vouchers = [];
  String _lastRaw = '';

  /// Gọi khi đổi tài khoản (từ ProxyProvider trong main.dart).
  void setUser(String phone) {
    if (phone == _phone) return;
    _phone = phone;
    _spent = 0;
    _vouchers = [];
    _lastRaw = '';
    if (phone.isNotEmpty) refresh();
  }

  int get spent => _spent;

  List<Voucher> get vouchers => List.unmodifiable(_vouchers);

  List<Voucher> get unused => _vouchers.where((v) => !v.used).toList();

  /// Điểm còn dùng được = tổng điểm đã tích lũy trừ điểm đã đổi.
  int available(int earned) => max(0, earned - _spent);

  Future<void> refresh() async {
    final phone = _phone;
    if (phone.isEmpty) return;
    try {
      final data = await _api.get('/api/rewards');
      if (_phone != phone) return;
      _apply(data);
    } on ApiException {
      // giữ dữ liệu cũ
    }
  }

  void _apply(dynamic data) {
    final raw = jsonEncode(data);
    if (raw == _lastRaw) return;
    _lastRaw = raw;

    final map = data as Map<String, dynamic>;
    _spent = (map['spentPoints'] as num).toInt();
    _vouchers = (map['vouchers'] as List<dynamic>)
        .map((e) => Voucher.fromJson(e as Map<String, dynamic>))
        .toList();
    notifyListeners();
  }

  /// Trả về null nếu đổi thành công, ngược lại trả về thông báo lỗi.
  Future<String?> redeem(RewardOption option, int earned) async {
    if (_phone.isEmpty) return 'Bạn chưa đăng nhập';
    if (available(earned) < option.points) return 'Bạn chưa đủ điểm để đổi';
    try {
      final data = await _api.post('/api/rewards/redeem', {
        'points': option.points,
      });
      _apply(data);
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }
}
