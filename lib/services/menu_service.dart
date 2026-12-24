import '../models/models.dart';

abstract class MenuService {
  List<Category> getCategories();
  List<Product> getProducts();
}

/// Dữ liệu thực đơn MẪU. Tuần sau thay bằng gọi API.
class MockMenuService implements MenuService {
  static const _categories = [
    Category(1, 'Cà phê'),
    Category(2, 'Trà'),
    Category(3, 'Sinh tố'),
    Category(4, 'Bánh'),
  ];

  static const _products = [
    Product(
      id: 1,
      categoryId: 1,
      name: 'Cà phê ',
      description: 'Đậm đà, vị cà phê Việt truyền thống',
      price: 25000,
      icon: '☕',
    ),
    Product(
      id: 2,
      categoryId: 1,
      name: 'Cà phê sữa đá',
      description: 'Cà phê phin pha cùng sữa đặc',
      price: 29000,
      icon: '☕',
    ),
    Product(
      id: 3,
      categoryId: 1,
      name: 'Bạc xỉu',
      description: 'Nhiều sữa, ít cà phê, ngọt dịu',
      price: 32000,
      icon: '🥛',
    ),
    Product(
      id: 4,
      categoryId: 1,
      name: 'Cappuccino',
      description: 'Espresso, sữa nóng và lớp bọt mịn',
      price: 45000,
      icon: '☕',
    ),
    Product(
      id: 5,
      categoryId: 2,
      name: 'Trà đào cam sả',
      description: 'Trà đen, đào miếng, cam và sả',
      price: 39000,
      icon: '🍑',
    ),
    Product(
      id: 6,
      categoryId: 2,
      name: 'Trà vải',
      description: 'Trà thơm kèm vải thiều ngọt mát',
      price: 39000,
      icon: '🍵',
    ),
    Product(
      id: 7,
      categoryId: 3,
      name: 'Sinh tố bơ',
      description: 'Bơ sáp xay cùng sữa, béo mịn',
      price: 45000,
      icon: '🥑',
    ),
    Product(
      id: 8,
      categoryId: 3,
      name: 'Sinh tố dâu',
      description: 'Dâu tươi xay mát lạnh',
      price: 42000,
      icon: '🍓',
    ),
    Product(
      id: 9,
      categoryId: 4,
      name: 'Bánh tiramisu',
      description: 'Vị cà phê và kem phô mai',
      price: 38000,
      icon: '🍰',
    ),
    Product(
      id: 10,
      categoryId: 4,
      name: 'Bánh croissant',
      description: 'Bơ thơm, vỏ giòn nhiều lớp',
      price: 30000,
      icon: '🥐',
    ),
  ];

  @override
  List<Category> getCategories() => _categories;

  @override
  List<Product> getProducts() => _products;
}
