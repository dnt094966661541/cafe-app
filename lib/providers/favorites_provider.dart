import 'package:flutter/foundation.dart';

import '../services/api_client.dart';
import '../widgets/toast.dart';

/// Món yêu thích của từng tài khoản, lưu trên máy chủ.
class FavoritesProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient.instance;
  final Set<int> _ids = {};
  String _phone = '';

  Set<int> get ids => Set.unmodifiable(_ids);
  bool isFavorite(int id) => _ids.contains(id);

  /// Gọi khi đổi tài khoản (từ ProxyProvider trong main.dart).
  void setUser(String phone) {
    if (phone == _phone) return;
    _phone = phone;
    _ids.clear();
    if (phone.isNotEmpty) refresh();
  }

  Future<void> refresh() async {
    final phone = _phone;
    if (phone.isEmpty) return;
    try {
      final data = await _api.get('/api/favorites');
      if (_phone != phone) return; // đã đổi tài khoản trong lúc chờ
      _ids
        ..clear()
        ..addAll((data as List<dynamic>).map((e) => (e as num).toInt()));
      notifyListeners();
    } on ApiException {
      // giữ dữ liệu cũ
    }
  }

  Future<void> toggle(int id) async {
    if (_phone.isEmpty) return;

    // Cập nhật ngay cho mượt, nếu lỗi thì hoàn lại.
    final was = _ids.contains(id);
    if (was) {
      _ids.remove(id);
    } else {
      _ids.add(id);
    }
    notifyListeners();

    try {
      await _api.post('/api/favorites/$id/toggle');
    } on ApiException catch (e) {
      if (was) {
        _ids.add(id);
      } else {
        _ids.remove(id);
      }
      notifyListeners();
      showNotice(e.message);
    }
  }
}
