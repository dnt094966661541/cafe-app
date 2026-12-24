import 'package:flutter/foundation.dart' hide Category;

import '../models/models.dart';
import '../services/menu_service.dart';

class MenuProvider extends ChangeNotifier {
  MenuProvider(this._service) {
    categories = [const Category(0, 'Tất cả'), ..._service.getCategories()];
    _selected = categories.first;
  }

  final MenuService _service;
  late final List<Category> categories;
  late Category _selected;

  Category get selected => _selected;

  List<Product> get products {
    final all = _service.getProducts();
    if (_selected.id == 0) return all;
    return all.where((p) => p.categoryId == _selected.id).toList();
  }

  void select(Category category) {
    _selected = category;
    notifyListeners();
  }
}