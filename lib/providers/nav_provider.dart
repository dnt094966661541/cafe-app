import 'package:flutter/foundation.dart';

/// Giữ tab đang chọn của thanh điều hướng dưới
/// (khách: 0 Thực đơn, 1 Giỏ hàng, 2 Đơn hàng, 3 Tài khoản).
class NavProvider extends ChangeNotifier {
  int index = 0;

  void setIndex(int value) {
    index = value;
    notifyListeners();
  }
}
