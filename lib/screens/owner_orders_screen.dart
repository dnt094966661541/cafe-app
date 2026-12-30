import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/order_provider.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/notification_bell.dart';
import '../widgets/toast.dart';
import 'orders_screen.dart' show statusColor;

class OwnerOrdersScreen extends StatefulWidget {
  const OwnerOrdersScreen({super.key});

  @override
  State<OwnerOrdersScreen> createState() => _OwnerOrdersScreenState();
}

class _OwnerOrdersScreenState extends State<OwnerOrdersScreen> {
  String? _filter; // null = tất cả

  static const _statuses = [
    'Chờ xác nhận',
    'Đang pha chế',
    'Hoàn thành',
    'Đã hủy',
  ];

  Future<void> _change(Order o, String to, String message) async {
    final error = await context.read<OrderProvider>().setStatus(o, to);
    showNotice(error ?? message);
  }

  Future<void> _togglePayment(Order o) async {
    final paid = !o.isPaid;
    final error = await context.read<OrderProvider>().setPaymentStatus(o, paid);
    showNotice(
      error ??
          (paid
              ? 'Đã xác nhận thanh toán đơn ${o.code}'
              : 'Đã chuyển đơn ${o.code} về chưa thanh toán'),
    );
  }

  Future<void> _reject(Order o) async {
    final orders = context.read<OrderProvider>();
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _RejectDialog(code: o.code),
    );
    if (reason == null) return;

    final error = await orders.setStatus(o, 'Đã hủy', reason: reason);
    showNotice(error ?? 'Đã hủy đơn ${o.code}');
  }

  Widget _chip(String label, String? value, int count) {
    final selected = _filter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text('$label ($count)'),
        selected: selected,
        onSelected: (_) => setState(() => _filter = value),
        selectedColor: AppColors.cream,
        backgroundColor: Colors.white,
        side: BorderSide(color: selected ? AppColors.brown : AppColors.border),
        labelStyle: const TextStyle(color: AppColors.dark),
        showCheckmark: false,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  Widget _actions(Order o) {
    const compact = Size.fromHeight(44);

    if (o.status == 'Chờ xác nhận') {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: compact,
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
              ),
              onPressed: () => _reject(o),
              child: const Text('Từ chối'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: compact),
              onPressed: () => _change(
                o,
                'Đang pha chế',
                'Đã nhận đơn ${o.code}, bắt đầu pha chế',
              ),
              child: const Text('Nhận đơn'),
            ),
          ),
        ],
      );
    }
    if (o.status == 'Đang pha chế') {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: compact,
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
              ),
              onPressed: () => _reject(o),
              child: const Text('Hủy đơn'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: compact),
              onPressed: () =>
                  _change(o, 'Hoàn thành', 'Đơn ${o.code} đã hoàn thành'),
              child: const Text('Hoàn thành'),
            ),
          ),
        ],
      );
    }
    return const SizedBox.shrink();
  }

  Widget _card(Order o) {
    return Container(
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
            'Khách: ${o.ownerPhone}  •  ${o.timeText}',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          Text(
            o.fulfillment.label,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          if (o.pickupText.isNotEmpty)
            Text(
              o.pickupText,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.warning,
              ),
            ),
          if (o.fulfillment.isDelivery && o.fulfillment.address.isNotEmpty)
            Text(
              'Giao đến: ${o.fulfillment.address}',
              style: const TextStyle(fontSize: 12, color: AppColors.brown),
            ),
          const SizedBox(height: 8),
          Text(
            o.summary,
            style: const TextStyle(fontSize: 14, color: AppColors.dark),
          ),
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
              if (o.discount > 0)
                Text(
                  'Đã giảm ${formatMoney(o.discount)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.success,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(
                o.paymentMethod == PaymentMethod.qr
                    ? Icons.qr_code_2
                    : Icons.payments_outlined,
                size: 16,
                color: AppColors.muted,
              ),
              const SizedBox(width: 4),
              Text(
                o.paymentLabel,
                style: const TextStyle(fontSize: 12, color: AppColors.dark),
              ),
              const Spacer(),
              Text(
                o.paymentStatus,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: o.isPaid ? AppColors.success : AppColors.warning,
                ),
              ),
            ],
          ),
          if (o.status != 'Đã hủy')
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _togglePayment(o),
                icon: Icon(
                  o.isPaid ? Icons.undo : Icons.check_circle_outline,
                  size: 18,
                ),
                label: Text(
                  o.isPaid
                      ? 'Hoàn tác thanh toán'
                      : (o.paymentMethod == PaymentMethod.qr
                            ? 'Xác nhận đã nhận CK'
                            : 'Xác nhận đã thu tiền'),
                ),
              ),
            ),
          if (o.status == 'Chờ xác nhận' || o.status == 'Đang pha chế') ...[
            const SizedBox(height: 10),
            _actions(o),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = context.watch<OrderProvider>().allOrders;
    final list = _filter == null
        ? all
        : all.where((o) => o.status == _filter).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý đơn hàng'),
        actions: const [NotificationBell()],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
              children: [
                _chip('Tất cả', null, all.length),
                for (final s in _statuses)
                  _chip(s, s, all.where((o) => o.status == s).length),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('📭', style: TextStyle(fontSize: 56)),
                        SizedBox(height: 8),
                        Text(
                          'Không có đơn hàng nào',
                          style: TextStyle(
                            fontSize: 16,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _card(list[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Hộp thoại chọn lý do khi chủ quán từ chối hoặc hủy đơn.
class _RejectDialog extends StatefulWidget {
  const _RejectDialog({required this.code});

  final String code;

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  static const _reasons = [
    'Hết nguyên liệu',
    'Quán sắp đóng cửa',
    'Quá tải đơn hàng',
    'Lý do khác',
  ];

  final _extra = TextEditingController();
  int _selected = 0;

  @override
  void dispose() {
    _extra.dispose();
    super.dispose();
  }

  void _confirm() {
    final extra = _extra.text.trim();
    var reason = _reasons[_selected];
    if (extra.isNotEmpty) {
      reason = _selected == _reasons.length - 1 ? extra : '$reason - $extra';
    }
    Navigator.pop(context, reason);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Hủy đơn ${widget.code}?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Chọn lý do, khách hàng sẽ nhận được thông báo.',
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (var i = 0; i < _reasons.length; i++)
                  ChoiceChip(
                    label: Text(_reasons[i]),
                    selected: _selected == i,
                    onSelected: (_) => setState(() => _selected = i),
                    selectedColor: AppColors.cream,
                    showCheckmark: false,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _extra,
              maxLength: 60,
              decoration: const InputDecoration(
                hintText: 'Ghi chú thêm (không bắt buộc)',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Giữ lại'),
        ),
        TextButton(onPressed: _confirm, child: const Text('Hủy đơn')),
      ],
    );
  }
}
