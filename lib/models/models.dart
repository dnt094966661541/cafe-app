import '../utils.dart';

class Category {
  const Category(this.id, this.name);
  final int id;
  final String name;
}

class Product {
  const Product({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.description,
    required this.price,
    required this.icon,
  });

  final int id;
  final int categoryId;
  final String name;
  final String description;
  final int price;
  final String icon;

  String get priceText => formatMoney(price);
}

class CartItem {
  CartItem(this.product, {this.quantity = 1});

  final Product product;
  int quantity;

  int get lineTotal => product.price * quantity;
  String get lineTotalText => formatMoney(lineTotal);
}

class Order {
  const Order({
    required this.id,
    required this.createdAt,
    required this.total,
    required this.status,
    required this.summary,
  });

  final int id;
  final DateTime createdAt;
  final int total;
  final String status; // Chờ xác nhận | Đang pha chế | Hoàn thành
  final String summary;

  String get code => '#${id.toString().padLeft(3, '0')}';
  String get totalText => formatMoney(total);

  String get timeText {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(createdAt.hour)}:${two(createdAt.minute)} '
        '${two(createdAt.day)}/${two(createdAt.month)}/${createdAt.year}';
  }
}