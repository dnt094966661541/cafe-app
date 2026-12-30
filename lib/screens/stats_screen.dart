import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/menu_provider.dart';
import '../providers/order_provider.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/toast.dart';

enum _Period { today, week, all }

String _maskPhone(String p) =>
    p.length < 6 ? p : '${p.substring(0, 3)}****${p.substring(p.length - 3)}';

class _Bar {
  const _Bar(this.label, this.value, this.valueText);

  final String label;
  final int value;
  final String valueText;
}

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  _Period _period = _Period.today;

  Widget _kpi(String label, String value, IconData icon, {Color? color}) {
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
          Icon(icon, color: color ?? AppColors.brown),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _pair(Widget a, Widget b) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: a),
          const SizedBox(width: 12),
          Expanded(child: b),
        ],
      ),
    ),
  );

  Widget _title(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 12, 0, 8),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: AppColors.dark,
      ),
    ),
  );

  Widget _empty(String text) =>
      Text(text, style: const TextStyle(fontSize: 13, color: AppColors.muted));

  /// Danh sách thanh ngang có độ dài theo giá trị.
  Widget _barList(List<_Bar> bars) {
    var maxV = 1;
    for (final b in bars) {
      if (b.value > maxV) maxV = b.value;
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          for (final b in bars)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          b.label,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                      Text(
                        b.valueText,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: b.value / maxV,
                      minHeight: 6,
                      backgroundColor: AppColors.cream,
                      color: AppColors.brown,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Biểu đồ cột doanh thu 7 ngày gần nhất (chỉ tính đơn Hoàn thành).
  Widget _revenueChart(List<Order> all) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = List.generate(7, (i) => today.subtract(Duration(days: 6 - i)));

    final values = [
      for (final d in days)
        all
            .where(
              (o) =>
                  o.status == 'Hoàn thành' &&
                  o.createdAt.year == d.year &&
                  o.createdAt.month == d.month &&
                  o.createdAt.day == d.day,
            )
            .fold<int>(0, (s, o) => s + o.total),
    ];
    var maxV = 0;
    for (final v in values) {
      if (v > maxV) maxV = v;
    }

    double barHeight(int v) {
      if (maxV == 0) return 3.0;
      final h = v * 80.0 / maxV;
      return h < 3.0 ? 3.0 : h;
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          values[i] == 0
                              ? ''
                              : '${(values[i] / 1000).round()}k',
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          height: barHeight(values[i]),
                          margin: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: values[i] == 0
                                ? AppColors.border
                                : AppColors.brown,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final d in days)
                Expanded(
                  child: Text(
                    '${d.day}/${d.month}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.muted,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _reply(Order o) async {
    final orders = context.read<OrderProvider>();
    final text = await showDialog<String>(
      context: context,
      builder: (_) => _ReplyDialog(initial: o.ownerReply),
    );
    if (text == null) return;

    final error = await orders.reply(o, text);
    showNotice(error ?? 'Đã gửi phản hồi cho khách');
  }

  Widget _reviewTile(Order o) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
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
              Row(
                children: [
                  for (var s = 1; s <= 5; s++)
                    Icon(
                      s <= o.rating ? Icons.star : Icons.star_border,
                      size: 18,
                      color: AppColors.warning,
                    ),
                ],
              ),
              Text(
                '${_maskPhone(o.ownerPhone)} • ${o.code}',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
          if (o.review.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '“${o.review}”',
                style: const TextStyle(
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                  color: AppColors.dark,
                ),
              ),
            ),
          if (o.ownerReply.isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Quán phản hồi: ${o.ownerReply}',
                style: const TextStyle(fontSize: 13, color: AppColors.text),
              ),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _reply(o),
              icon: const Icon(Icons.reply, size: 18),
              label: Text(o.ownerReply.isEmpty ? 'Phản hồi' : 'Sửa phản hồi'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = context.watch<OrderProvider>().allOrders;
    final categories = context.watch<MenuProvider>().categories;

    // Lọc theo khoảng thời gian.
    final now = DateTime.now();
    DateTime? since;
    if (_period == _Period.today) {
      since = DateTime(now.year, now.month, now.day);
    } else if (_period == _Period.week) {
      since = now.subtract(const Duration(days: 7));
    }
    final orders = all
        .where((o) => since == null || !o.createdAt.isBefore(since))
        .toList();

    final done = orders.where((o) => o.status == 'Hoàn thành').toList();
    final revenue = done.fold<int>(0, (s, o) => s + o.total);
    final average = done.isEmpty ? 0 : revenue ~/ done.length;
    final cancelled = orders.where((o) => o.status == 'Đã hủy').length;
    final active = orders
        .where((o) => o.status == 'Chờ xác nhận' || o.status == 'Đang pha chế')
        .length;

    // Món bán chạy và doanh thu theo nhóm (chỉ tính đơn đã hoàn thành).
    final Map<String, int> qty = {};
    final Map<int, int> byCategory = {};
    for (final o in done) {
      for (final i in o.items) {
        qty[i.product.name] = (qty[i.product.name] ?? 0) + i.quantity;
        byCategory[i.product.categoryId] =
            (byCategory[i.product.categoryId] ?? 0) + i.lineTotal;
      }
    }
    final top = qty.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    String categoryName(int id) {
      for (final c in categories) {
        if (c.id == id) return c.name;
      }
      return 'Nhóm $id';
    }

    final catBars =
        (byCategory.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value)))
            .map(
              (e) => _Bar(categoryName(e.key), e.value, formatMoney(e.value)),
            )
            .toList();

    // Khung giờ đông khách (các đơn không bị hủy).
    const slots = [
      'Sáng (6h-11h)',
      'Trưa (11h-14h)',
      'Chiều (14h-18h)',
      'Tối (18h-22h)',
      'Khác',
    ];
    final slotCount = List<int>.filled(slots.length, 0);
    for (final o in orders.where((o) => o.status != 'Đã hủy')) {
      final h = o.createdAt.hour;
      final idx = h >= 6 && h < 11
          ? 0
          : h >= 11 && h < 14
          ? 1
          : h >= 14 && h < 18
          ? 2
          : h >= 18 && h < 22
          ? 3
          : 4;
      slotCount[idx]++;
    }
    final hourBars = [
      for (var i = 0; i < slots.length; i++)
        _Bar(slots[i], slotCount[i], '${slotCount[i]} đơn'),
    ];
    final hasHourData = slotCount.any((c) => c > 0);

    // Đánh giá.
    final rated = orders.where((o) => o.rating > 0).toList();
    final avgRating = rated.isEmpty
        ? 0.0
        : rated.fold<int>(0, (s, o) => s + o.rating) / rated.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Thống kê')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<_Period>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment<_Period>(
                  value: _Period.today,
                  label: Text('Hôm nay'),
                ),
                ButtonSegment<_Period>(
                  value: _Period.week,
                  label: Text('7 ngày'),
                ),
                ButtonSegment<_Period>(
                  value: _Period.all,
                  label: Text('Tất cả'),
                ),
              ],
              selected: {_period},
              onSelectionChanged: (v) => setState(() => _period = v.first),
            ),
          ),
          const SizedBox(height: 16),
          _pair(
            _kpi(
              'Doanh thu',
              formatMoney(revenue),
              Icons.payments_outlined,
              color: AppColors.success,
            ),
            _kpi(
              'Đơn hoàn thành',
              '${done.length}',
              Icons.check_circle_outline,
            ),
          ),
          _pair(
            _kpi('Giá trị TB mỗi đơn', formatMoney(average), Icons.trending_up),
            _kpi(
              'Đang xử lý',
              '$active',
              Icons.hourglass_bottom,
              color: AppColors.warning,
            ),
          ),
          _pair(
            _kpi(
              'Đơn đã hủy',
              '$cancelled',
              Icons.cancel_outlined,
              color: AppColors.error,
            ),
            _kpi(
              'Đánh giá trung bình',
              rated.isEmpty ? 'Chưa có' : '${avgRating.toStringAsFixed(1)} ★',
              Icons.star_outline,
              color: AppColors.warning,
            ),
          ),
          const Text(
            'Doanh thu chỉ tính các đơn đã hoàn thành (gồm phí giao hàng khách đã trả).',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),

          _title('Doanh thu 7 ngày gần nhất'),
          _revenueChart(all),

          _title('Món bán chạy'),
          if (top.isEmpty)
            _empty('Chưa có đơn hoàn thành trong khoảng thời gian này.')
          else
            _barList([
              for (final e in top.take(5))
                _Bar(e.key, e.value, '${e.value} phần'),
            ]),

          _title('Doanh thu theo nhóm món'),
          if (catBars.isEmpty)
            _empty('Chưa có đơn hoàn thành trong khoảng thời gian này.')
          else
            _barList(catBars),

          _title('Khung giờ đông khách'),
          if (!hasHourData)
            _empty('Chưa có đơn trong khoảng thời gian này.')
          else
            _barList(hourBars),

          _title('Đánh giá của khách'),
          if (rated.isEmpty)
            _empty('Chưa có đánh giá nào.')
          else
            for (final o in rated.take(5)) _reviewTile(o),
        ],
      ),
    );
  }
}

/// Hộp thoại soạn phản hồi cho đánh giá. Trả về nội dung, hoặc null nếu hủy.
class _ReplyDialog extends StatefulWidget {
  const _ReplyDialog({required this.initial});

  final String initial;

  @override
  State<_ReplyDialog> createState() => _ReplyDialogState();
}

class _ReplyDialogState extends State<_ReplyDialog> {
  late final TextEditingController _c = TextEditingController(
    text: widget.initial,
  );
  String _error = '';

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _send() {
    final text = _c.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Vui lòng nhập nội dung phản hồi');
      return;
    }
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Phản hồi đánh giá'),
      content: TextField(
        controller: _c,
        autofocus: true,
        maxLines: 3,
        maxLength: 300,
        decoration: InputDecoration(
          hintText: 'Cảm ơn bạn đã ủng hộ quán...',
          errorText: _error.isEmpty ? null : _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        TextButton(onPressed: _send, child: const Text('Gửi')),
      ],
    );
  }
}
