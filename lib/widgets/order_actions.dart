import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/cart_provider.dart';
import '../providers/menu_provider.dart';
import '../providers/nav_provider.dart';
import '../providers/order_provider.dart';
import 'dialogs.dart';
import 'toast.dart';

/// Hủy đơn (có hộp thoại xác nhận). Dùng chung cho danh sách và chi tiết đơn.
Future<void> cancelOrder(BuildContext context, Order order) async {
  final orders = context.read<OrderProvider>();

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Hủy đơn ${order.code}?'),
      content: const Text('Đơn hàng sẽ bị hủy và không thể hoàn tác.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Giữ lại'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Hủy đơn'),
        ),
      ],
    ),
  );
  if (ok != true) return;

  final error = await orders.cancel(order);
  showNotice(error ?? 'Đã hủy đơn ${order.code}');
}

/// Đánh giá đơn đã hoàn thành.
Future<void> reviewOrder(BuildContext context, Order order) async {
  final orders = context.read<OrderProvider>();

  final result = await showDialog<ReviewResult>(
    context: context,
    builder: (_) => ReviewDialog(orderCode: order.code),
  );
  if (result == null) return;

  final error = await orders.review(order, result.stars, result.text);
  showNotice(error ?? 'Cảm ơn bạn đã đánh giá!');
}

/// Đặt lại: đưa các món của đơn cũ vào giỏ theo thực đơn và giá HIỆN TẠI.
/// Món đã hết hàng hoặc không còn trong thực đơn sẽ được bỏ qua.
void reorderOrder(BuildContext context, Order order) {
  final cart = context.read<CartProvider>();
  final nav = context.read<NavProvider>();
  final menu = context.read<MenuProvider>();

  var added = 0;
  var skipped = 0;
  for (final item in order.items) {
    final current = menu.byId(item.product.id);
    if (current == null || !current.available) {
      skipped++;
      continue;
    }
    cart.addItem(
      CartItem(
        current,
        size: current.hasSize ? (item.size ?? 'S') : null,
        note: item.note,
        quantity: item.quantity,
      ),
    );
    added++;
  }

  // Nếu đang ở trang chi tiết đơn thì quay về khung chính trước.
  Navigator.of(context).popUntil((route) => route.isFirst);

  if (added == 0) {
    showNotice('Các món của đơn ${order.code} hiện đã hết hàng');
    return;
  }
  nav.setIndex(1);
  showNotice(
    skipped == 0
        ? 'Đã thêm các món của đơn ${order.code} vào giỏ'
        : 'Đã thêm $added món vào giỏ, $skipped món tạm hết hàng',
  );
}
