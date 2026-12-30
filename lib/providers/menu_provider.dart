import 'dart:convert';

import 'package:flutter/foundation.dart' hide Category;

import '../models/models.dart';
import '../services/api_client.dart';
import '../utils.dart';
import '../widgets/toast.dart';

enum SortMode { none, priceAsc, priceDesc, name, sold }

class MenuProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient.instance;

  List<Category> categories = const [Category(0, 'Tất cả')];
  List<Product> _products = const [];
  Category _selected = const Category(0, 'Tất cả');
  String _query = '';
  bool _onlyFavorites = false;
  SortMode _sort = SortMode.none;

  /// true sau khi đã tải được thực đơn ít nhất một lần.
  bool ready = false;
  String _lastRaw = '';

  Category get selected => _selected;
  String get query => _query;
  bool get onlyFavorites => _onlyFavorites;
  SortMode get sort => _sort;

  /// 3 món bán chạy nhất (chỉ tính món đã bán được ít nhất 1 phần).
  Set<int> get topSellerIds {
    final list = _products.where((p) => p.sold > 0).toList()
      ..sort((a, b) => b.sold.compareTo(a.sold));
    return list.take(3).map((p) => p.id).toSet();
  }

  /// Toàn bộ món kể cả món đã hết hàng (dành cho chủ quán).
  List<Product> get allProducts => _products;

  Product? byId(int id) {
    for (final p in _products) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Tải thực đơn từ máy chủ. Chỉ báo thay đổi khi dữ liệu thật sự khác.
  Future<void> refresh() async {
    try {
      final data = await _api.get('/api/menu');
      final raw = jsonEncode(data);
      if (raw == _lastRaw) return;
      _lastRaw = raw;

      final map = data as Map<String, dynamic>;
      categories = [
        const Category(0, 'Tất cả'),
        ...(map['categories'] as List<dynamic>).map(
          (e) => Category.fromJson(e as Map<String, dynamic>),
        ),
      ];
      _products = (map['products'] as List<dynamic>)
          .map((e) => Product.fromJson(e as Map<String, dynamic>))
          .toList();

      if (!categories.any((c) => c.id == _selected.id)) {
        _selected = categories.first;
      }
      ready = true;
      notifyListeners();
    } on ApiException {
      // Mất mạng: giữ dữ liệu cũ, lần tải sau sẽ thử lại.
    }
  }

  /// Danh sách món khách nhìn thấy: bỏ món hết hàng, rồi lọc theo nhóm,
  /// yêu thích, từ khóa và sắp xếp.
  List<Product> filtered(Set<int> favoriteIds) {
    Iterable<Product> list = _products.where((p) => p.available);

    if (_selected.id != 0) {
      list = list.where((p) => p.categoryId == _selected.id);
    }
    if (_onlyFavorites) {
      list = list.where((p) => favoriteIds.contains(p.id));
    }
    final q = removeDiacritics(_query.trim());
    if (q.isNotEmpty) {
      list = list.where(
        (p) =>
            removeDiacritics(p.name).contains(q) ||
            removeDiacritics(p.description).contains(q),
      );
    }

    final result = list.toList();
    switch (_sort) {
      case SortMode.priceAsc:
        result.sort((a, b) => a.price.compareTo(b.price));
        break;
      case SortMode.priceDesc:
        result.sort((a, b) => b.price.compareTo(a.price));
        break;
      case SortMode.name:
        result.sort(
          (a, b) =>
              removeDiacritics(a.name).compareTo(removeDiacritics(b.name)),
        );
        break;
      case SortMode.sold:
        result.sort((a, b) => b.sold.compareTo(a.sold));
        break;
      case SortMode.none:
        break;
    }
    return result;
  }

  void select(Category category) {
    _selected = category;
    notifyListeners();
  }

  void setQuery(String value) {
    _query = value;
    notifyListeners();
  }

  void toggleOnlyFavorites() {
    _onlyFavorites = !_onlyFavorites;
    notifyListeners();
  }

  void setSort(SortMode mode) {
    _sort = mode;
    notifyListeners();
  }

  /// Đặt lại mọi bộ lọc (dùng khi đăng xuất).
  void reset() {
    _selected = categories.first;
    _query = '';
    _onlyFavorites = false;
    _sort = SortMode.none;
    notifyListeners();
  }

  // ===== Dành cho chủ quán =====

  /// Thêm món mới (id == null) hoặc sửa món có sẵn.
  /// Trả về null nếu lưu thành công, ngược lại trả về thông báo lỗi từ máy chủ.
  Future<String?> saveProduct({
    int? id,
    required int categoryId,
    required String name,
    required String description,
    required int price,
  }) async {
    final body = {
      'categoryId': categoryId,
      'name': name,
      'description': description,
      'price': price,
    };
    try {
      if (id == null) {
        await _api.post('/api/admin/products', body);
      } else {
        await _api.put('/api/admin/products/$id', body);
      }
      _lastRaw = '';
      await refresh();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<void> setAvailable(Product product, bool available) async {
    try {
      await _api.put('/api/admin/products/${product.id}/availability', {
        'available': available,
      });
      _lastRaw = '';
      await refresh();
    } on ApiException catch (e) {
      showNotice(e.message);
    }
  }
}
