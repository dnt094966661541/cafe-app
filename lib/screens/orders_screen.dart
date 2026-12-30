import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/order_provider.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/order_actions.dart';
import 'order_detail_screen.dart';

Color statusColor(String status) {
  switch (status) {
    case 'Hoàn thành':
      return AppColors.success;
    case 'Đang pha chế':
      return AppColors.warning;
    case 'Đã hủy':
      return AppColors.muted;
    default:
      return AppColors.brown;
  }
}

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrderProvider>().orders;

    return Scaffold(
      appBar: AppBar(title: const Text('Đơn hàng')),
      body: orders.isEmpty
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('🧾', style: TextStyle(fontSize: 64)),
                  SizedBox(height: 8),
                  Text(
                    'Chưa có đơn hàng nào',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.dark,
                    ),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final o = orders[i];
                return GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => OrderDetailScreen(orderId: o.id),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              o.code,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.text,
                              ),
                            ),
                            Text(
                              o.status,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: statusColor(o.status),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${o.timeText}  •  ${o.fulfillment.label}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                        if (o.pickupText.isNotEmpty)
                          Text(
                            o.pickupText,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.warning,
                            ),
                          ),
                        const SizedBox(height: 6),
                        Text(
                          o.summary,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.dark,
                          ),
                        ),
                        if (o.discount > 0) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Đã giảm: ${formatMoney(o.discount)}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.success,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              o.totalText,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.brown,
                              ),
                            ),
                            const Row(
                              children: [
                                Text(
                                  'Chi tiết',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.muted,
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right,
                                  size: 18,
                                  color: AppColors.muted,
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (o.rating > 0) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              for (var s = 1; s <= 5; s++)
                                Icon(
                                  s <= o.rating
                                      ? Icons.star
                                      : Icons.star_border,
                                  size: 18,
                                  color: AppColors.warning,
                                ),
                            ],
                          ),
                        ],
                        Wrap(
                          alignment: WrapAlignment.end,
                          children: [
                            if (o.canCancel)
                              TextButton(
                                onPressed: () => cancelOrder(context, o),
                                child: const Text(
                                  'Hủy đơn',
                                  style: TextStyle(color: AppColors.error),
                                ),
                              ),
                            if (o.canReview)
                              TextButton.icon(
                                onPressed: () => reviewOrder(context, o),
                                icon: const Icon(Icons.star_outline, size: 18),
                                label: const Text('Đánh giá'),
                              ),
                            if (o.items.isNotEmpty)
                              TextButton.icon(
                                onPressed: () => reorderOrder(context, o),
                                icon: const Icon(Icons.replay, size: 18),
                                label: const Text('Đặt lại'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
