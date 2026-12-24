import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/order_service.dart';

class OrderProvider extends ChangeNotifier {
  OrderProvider(this._service);

  final OrderService _service;

  List<Order> get orders => _service.getOrders();

  void placeOrder(List<CartItem> items, String note) {
    _service.placeOrder(items, note);
    notifyListeners();
  }
}