import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/order_provider.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/order_actions.dart';
import '../widgets/qr_payment_dialog.dart';
import 'orders_screen.dart' show statusColor;

class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key, required this.orderId});

  final int orderId;

  Widget _row(String label, String value, {Color? color, bool big = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: big ? 16 : 14, color: AppColors.dark),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: big ? 20 : 14,
              fontWeight: big ? FontWeight.bold : FontWeight.normal,
              color: color ?? (big ? AppColors.brown : AppColors.dark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: child,
    );
  }

  Widget _timeline(Order o) {
    if (o.status == 'Đã hủy') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF1EEEA),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.cancel_outlined, color: AppColors.muted),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Đơn hàng đã bị hủy',
                    style: TextStyle(color: AppColors.muted),
                  ),
                  if (o.cancelReason.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        'Lý do: ${o.cancelReason}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.dark,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    const labels = ['Chờ xác nhận', 'Đang pha chế', 'Hoàn thành'];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Column(
              children: [
                Icon(
                  o.stage >= i
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  size: 28,
                  color: o.stage >= i ? AppColors.success : AppColors.border,
                ),
                const SizedBox(height: 4),
                Text(
                  labels[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: o.stage == i
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: o.stage >= i ? AppColors.dark : AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrderProvider>().orders;
    final found = orders.where((o) => o.id == orderId);

    if (found.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chi tiết đơn hàng')),
        body: const Center(child: Text('Không tìm thấy đơn hàng')),
      );
    }
    final o = found.first;

    return Scaffold(
      appBar: AppBar(title: Text('Đơn ${o.code}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      o.status,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: statusColor(o.status),
                      ),
                    ),
                    Text(
                      o.timeText,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _timeline(o),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Nhận món',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.dark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  o.fulfillment.label,
                  style: const TextStyle(fontSize: 14, color: AppColors.text),
                ),
                if (o.pickupText.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      o.pickupText,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.warning,
                      ),
                    ),
                  ),
                if (o.fulfillment.isDelivery &&
                    o.fulfillment.address.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      o.fulfillment.address,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                if (o.note.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Ghi chú: ${o.note}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Các món',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.dark,
                  ),
                ),
                const SizedBox(height: 8),
                if (o.items.isEmpty)
                  Text(
                    o.summary,
                    style: const TextStyle(fontSize: 14, color: AppColors.text),
                  ),
                for (final i in o.items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${i.quantity}x ${i.title}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.text,
                                ),
                              ),
                              if (i.note.isNotEmpty)
                                Text(
                                  'Ghi chú: ${i.note}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontStyle: FontStyle.italic,
                                    color: AppColors.muted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Text(
                          i.lineTotalText,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.dark,
                          ),
                        ),
                      ],
                    ),
                  ),
                const Divider(height: 20, color: AppColors.line),
                _row('Tạm tính', formatMoney(o.subtotal)),
                if (o.discount > 0)
                  _row(
                    'Giảm giá',
                    '-${formatMoney(o.discount)}',
                    color: AppColors.success,
                  ),
                if (o.fulfillment.isDelivery)
                  _row(
                    'Phí giao hàng',
                    o.shippingFee == 0
                        ? 'Miễn phí'
                        : formatMoney(o.shippingFee),
                    color: o.shippingFee == 0 ? AppColors.success : null,
                  ),
                _row('Tổng cộng', o.totalText, big: true),
                const SizedBox(height: 6),
                _row('Thanh toán', o.paymentLabel),
                _row(
                  'Trạng thái TT',
                  o.paymentStatus,
                  color: o.isPaid ? AppColors.success : AppColors.warning,
                ),
                if (o.paymentMethod == PaymentMethod.qr &&
                    !o.isPaid &&
                    o.status != 'Đã hủy')
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: OutlinedButton.icon(
                      onPressed: () => showQrPaymentDialog(context, o),
                      icon: const Icon(Icons.qr_code_2, size: 20),
                      label: const Text('Xem mã QR chuyển khoản'),
                    ),
                  ),
                if (o.status == 'Hoàn thành')
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Điểm tích lũy: +${o.points}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.success,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (o.rating > 0) ...[
            const SizedBox(height: 12),
            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Đánh giá của bạn',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.dark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      for (var s = 1; s <= 5; s++)
                        Icon(
                          s <= o.rating ? Icons.star : Icons.star_border,
                          size: 22,
                          color: AppColors.warning,
                        ),
                    ],
                  ),
                  if (o.review.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '“${o.review}”',
                        style: const TextStyle(
                          fontSize: 13,
                          fontStyle: FontStyle.italic,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                  if (o.ownerReply.isNotEmpty)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(top: 10),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.cream,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.storefront,
                                size: 16,
                                color: AppColors.brown,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Phản hồi từ quán',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.brown,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            o.ownerReply,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (o.canCancel)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error, width: 1.5),
              ),
              onPressed: () => cancelOrder(context, o),
              child: const Text('Hủy đơn'),
            ),
          if (o.canReview) ...[
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => reviewOrder(context, o),
              child: const Text('Đánh giá đơn hàng'),
            ),
          ],
          if (o.items.isNotEmpty) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => reorderOrder(context, o),
              child: const Text('Đặt lại đơn này'),
            ),
          ],
        ],
      ),
    );
  }
}
