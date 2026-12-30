import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/api_client.dart';

/// Lịch sử thông báo của tài khoản hiện tại, lưu trên máy chủ.
class NotificationsProvider extends ChangeNotifier {
  NotificationsProvider({this.onNew});

  /// Gọi khi có thông báo mới đến trong lúc đang dùng app (để hiện thanh thông báo nhanh).
  final void Function(String message)? onNew;

  final ApiClient _api = ApiClient.instance;

  String _phone = '';
  List<AppNotice> _items = [];
  Set<int> _known = {};
  bool _firstLoad = true;
  String _lastRaw = '';

  List<AppNotice> get items => List.unmodifiable(_items);
  int get unread => _items.where((n) => !n.read).length;

  /// Gọi khi đổi tài khoản (từ ProxyProvider trong main.dart).
  void setUser(String phone) {
    if (phone == _phone) return;
    _phone = phone;
    _items = [];
    _known = {};
    _firstLoad = true;
    _lastRaw = '';
    if (phone.isNotEmpty) refresh();
  }

  Future<void> refresh() async {
    final phone = _phone;
    if (phone.isEmpty) return;
    try {
      final data = await _api.get('/api/notifications');
      if (_phone != phone) return;

      final raw = jsonEncode(data);
      if (raw == _lastRaw) return;
      _lastRaw = raw;

      final list = (data as List<dynamic>)
          .map((e) => AppNotice.fromApi(e as Map<String, dynamic>))
          .toList();

      // Lần tải đầu chỉ cập nhật chuông; các lần sau mới hiện thông báo nhanh.
      if (!_firstLoad) {
        final fresh = list
            .where((n) => !n.read && !_known.contains(n.id))
            .toList();
        if (fresh.isNotEmpty) onNew?.call(fresh.first.message);
      }
      _known = list.map((n) => n.id).toSet();
      _firstLoad = false;
      _items = list;
      notifyListeners();
    } on ApiException {
      // giữ dữ liệu cũ
    }
  }

  Future<void> markAllRead() async {
    if (unread == 0) return;
    for (final n in _items) {
      n.read = true;
    }
    notifyListeners();
    try {
      await _api.post('/api/notifications/read-all');
    } on ApiException {
      // lần tải sau sẽ đồng bộ lại
    }
  }

  Future<void> clear() async {
    _items = [];
    _known = {};
    notifyListeners();
    try {
      await _api.delete('/api/notifications');
    } on ApiException {
      // lần tải sau sẽ đồng bộ lại
    }
  }
}
