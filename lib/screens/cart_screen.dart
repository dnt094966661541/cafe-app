import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/cart_provider.dart';
import '../providers/coupons_provider.dart';
import '../providers/nav_provider.dart';
import '../providers/order_provider.dart';
import '../providers/rewards_provider.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/qr_payment_dialog.dart';
import '../widgets/toast.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _note = TextEditingController();
  final _coupon = TextEditingController();
  final _table = TextEditingController();
  final _address = TextEditingController();

  String _couponError = '';
  String _tableError = '';
  String _addressError = '';
  FulfillmentType _type = FulfillmentType.dineIn;
  PaymentMethod _payment = PaymentMethod.cash;
  int _pickup = 0; // hẹn nhận/giao sau bao nhiêu phút, 0 = ngay
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    _coupon.dispose();
    _table.dispose();
    _address.dispose();
    super.dispose();
  }

  void _applyCoupon() {
    final active = context.read<CouponsProvider>().active;
    final err = context.read<CartProvider>().applyCoupon(_coupon.text, active);
    setState(() => _couponError = err ?? '');
    if (err == null) _coupon.clear();
  }

  Future<void> _pickVoucher() async {
    final rewards = context.read<RewardsProvider>();
    final cart = context.read<CartProvider>();
    final list = rewards.unused;

    if (list.isEmpty) {
      setState(
        () => _couponError =
            'Bạn chưa có voucher nào. Hãy đổi điểm ở tab Tài khoản.',
      );
      return;
    }

    final picked = await showModalBottomSheet<Voucher>(
      context: context,
      backgroundColor: Colors.white,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Voucher của tôi',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.dark,
                ),
              ),
            ),
            for (final v in list)
              ListTile(
                leading: const Icon(
                  Icons.confirmation_number_outlined,
                  color: AppColors.brown,
                ),
                title: Text(v.label),
                subtitle: Text(
                  'Áp dụng cho đơn từ ${formatMoney(voucherMinSubtotal)}',
                ),
                onTap: () => Navigator.pop(ctx, v),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked == null) return;

    final err = cart.applyVoucher(picked);
    if (!mounted) return;
    setState(() => _couponError = err ?? '');
  }

  Future<void> _placeOrder() async {
    if (_busy) return;

    final cart = context.read<CartProvider>();
    final orders = context.read<OrderProvider>();
    final rewards = context.read<RewardsProvider>();
    final nav = context.read<NavProvider>();
    if (cart.isEmpty) return;

    var table = '';
    var address = '';

    if (_type == FulfillmentType.dineIn) {
      final n = int.tryParse(_table.text.trim());
      if (n == null || n < 1 || n > 99) {
        setState(() => _tableError = 'Vui lòng nhập số bàn từ 1 đến 99');
        return;
      }
      table = n.toString();
    }
    if (_type == FulfillmentType.delivery) {
      address = _address.text.trim();
      if (address.length < 10) {
        setState(
          () => _addressError =
              'Vui lòng nhập địa chỉ giao hàng đầy đủ (ít nhất 10 ký tự)',
        );
        return;
      }
    }

    final delivery = _type == FulfillmentType.delivery;

    // Chỉ gửi mã/voucher khi nó thật sự đang được áp dụng cho đơn này.
    final voucherId = cart.couponActive ? cart.voucherId : null;
    final couponCode = (cart.couponActive && voucherId == null)
        ? cart.coupon!.code
        : null;

    setState(() => _busy = true);
    final res = await orders.placeOrder(
      items: List.of(cart.items),
      note: _note.text,
      fulfillment: Fulfillment(_type, table: table, address: address),
      paymentMethod: _payment,
      couponCode: couponCode,
      voucherId: voucherId,
      pickupMinutes: _pickup,
    );
    if (!mounted) return;
    setState(() => _busy = false);

    if (res.error != null || res.order == null) {
      showNotice(res.error ?? 'Không thể đặt hàng');
      return;
    }

    final created = res.order!;
    final isQr = _payment == PaymentMethod.qr;

    cart.clear();
    rewards.refresh(); // voucher vừa dùng đã được máy chủ đánh dấu
    _note.clear();
    _table.clear();
    setState(() {
      _couponError = '';
      _tableError = '';
      _addressError = '';
      _pickup = 0;
      _payment = PaymentMethod.cash;
    });

    if (isQr) {
      await showQrPaymentDialog(context, created);
    } else {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Đặt hàng thành công'),
          content: Text(
            delivery
                ? 'Quán đã nhận đơn. Bạn thanh toán tiền mặt khi nhận hàng.'
                : 'Quán đã nhận đơn. Bạn thanh toán tiền mặt tại bàn.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
    nav.setIndex(2); // chuyển sang tab Đơn hàng
  }

  Widget _line(String label, String value, {Color? color, bool big = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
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

  Widget _panel(CartProvider cart, RewardsProvider rewards) {
    final coupon = cart.coupon;
    final delivery = _type == FulfillmentType.delivery;
    final fee = delivery ? deliveryFeeFor(cart.total) : 0;
    final grand = cart.total + fee;
    final activeCoupons = context.watch<CouponsProvider>().active;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Mã giảm giá / voucher
            if (coupon != null)
              Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.local_offer_outlined,
                      color: AppColors.brown,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            coupon.code,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.dark,
                            ),
                          ),
                          Text(
                            cart.couponActive
                                ? coupon.description
                                : 'Chưa đủ điều kiện: ${coupon.description}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          context.read<CartProvider>().removeCoupon(),
                      child: const Text('Bỏ'),
                    ),
                  ],
                ),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _coupon,
                      textCapitalization: TextCapitalization.characters,
                      onSubmitted: (_) => _applyCoupon(),
                      decoration: const InputDecoration(
                        hintText: 'Nhập mã giảm giá',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: _applyCoupon,
                    child: const Text('Áp dụng'),
                  ),
                ],
              ),
              if (_couponError.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    _couponError,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.error,
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _pickVoucher,
                  icon: const Icon(
                    Icons.confirmation_number_outlined,
                    size: 18,
                  ),
                  label: Text('Voucher của tôi (${rewards.unused.length})'),
                ),
              ),
              Text(
                activeCoupons.isEmpty
                    ? 'Hiện chưa có mã khuyến mãi'
                    : 'Mã thử: ${activeCoupons.map((c) => c.code).join(', ')}',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],

            // Hình thức nhận món
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<FulfillmentType>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment<FulfillmentType>(
                    value: FulfillmentType.dineIn,
                    label: Text('Tại quán'),
                  ),
                  ButtonSegment<FulfillmentType>(
                    value: FulfillmentType.takeaway,
                    label: Text('Mang đi'),
                  ),
                  ButtonSegment<FulfillmentType>(
                    value: FulfillmentType.delivery,
                    label: Text('Giao hàng'),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (v) {
                  final t = v.first;
                  setState(() {
                    _type = t;
                    _tableError = '';
                    _addressError = '';
                  });
                  // Tự điền địa chỉ của lần giao hàng trước.
                  if (t == FulfillmentType.delivery &&
                      _address.text.trim().isEmpty) {
                    _address.text = context
                        .read<OrderProvider>()
                        .lastDeliveryAddress;
                  }
                },
              ),
            ),
            if (_type == FulfillmentType.dineIn) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _table,
                keyboardType: TextInputType.number,
                maxLength: 2,
                decoration: InputDecoration(
                  hintText: 'Số bàn (1-99)',
                  counterText: '',
                  errorText: _tableError.isEmpty ? null : _tableError,
                ),
              ),
            ],
            if (delivery) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _address,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: 'Địa chỉ giao hàng (số nhà, đường, phường...)',
                  errorText: _addressError.isEmpty ? null : _addressError,
                ),
              ),
            ],

            // Hẹn giờ nhận món / giao hàng
            const SizedBox(height: 12),
            Text(
              delivery ? 'Giao sau' : 'Nhận sau',
              style: const TextStyle(fontSize: 13, color: AppColors.dark),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final m in pickupOptions)
                  ChoiceChip(
                    label: Text(m == 0 ? 'Ngay' : '$m phút'),
                    selected: _pickup == m,
                    onSelected: (_) => setState(() => _pickup = m),
                    selectedColor: AppColors.cream,
                    showCheckmark: false,
                  ),
              ],
            ),

            const SizedBox(height: 10),
            TextField(
              controller: _note,
              decoration: const InputDecoration(
                hintText: 'Ghi chú cho quán (để ở quầy, lấy lúc...)',
              ),
            ),

            // Phương thức thanh toán
            const SizedBox(height: 12),
            const Text(
              'Phương thức thanh toán',
              style: TextStyle(fontSize: 13, color: AppColors.dark),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<PaymentMethod>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment<PaymentMethod>(
                    value: PaymentMethod.cash,
                    icon: const Icon(Icons.payments_outlined, size: 18),
                    label: Text(
                      _type == FulfillmentType.dineIn
                          ? 'Tiền mặt tại bàn'
                          : 'Tiền mặt',
                    ),
                  ),
                  const ButtonSegment<PaymentMethod>(
                    value: PaymentMethod.qr,
                    icon: Icon(Icons.qr_code_2, size: 18),
                    label: Text('Chuyển khoản QR'),
                  ),
                ],
                selected: {_payment},
                onSelectionChanged: (v) => setState(() => _payment = v.first),
              ),
            ),
            const SizedBox(height: 12),

            _line('Tạm tính', formatMoney(cart.subtotal)),
            if (cart.discount > 0)
              _line(
                'Giảm giá',
                '-${formatMoney(cart.discount)}',
                color: AppColors.success,
              ),
            if (delivery)
              _line(
                'Phí giao hàng',
                fee == 0 ? 'Miễn phí' : formatMoney(fee),
                color: fee == 0 ? AppColors.success : null,
              ),
            if (delivery && fee > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  'Mua thêm ${formatMoney(freeDeliveryFrom - cart.total)} để được miễn phí giao hàng',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ),
            _line('Tổng cộng', formatMoney(grand), big: true),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy ? null : _placeOrder,
              child: _busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Đặt hàng'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final rewards = context.watch<RewardsProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Giỏ hàng')),
      body: cart.isEmpty
          ? const _EmptyCart()
          : LayoutBuilder(
              builder: (context, box) => Column(
                children: [
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: cart.items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final item = cart.items[i];
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.line),
                          ),
                          child: Row(
                            children: [
                              Text(
                                item.product.icon,
                                style: const TextStyle(fontSize: 32),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.text,
                                      ),
                                    ),
                                    if (item.note.isNotEmpty)
                                      Text(
                                        'Ghi chú: ${item.note}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontStyle: FontStyle.italic,
                                          color: AppColors.muted,
                                        ),
                                      ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.lineTotalText,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: AppColors.brown,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () =>
                                    context.read<CartProvider>().decrease(item),
                                icon: const Icon(Icons.remove_circle_outline),
                                color: AppColors.dark,
                              ),
                              Text(
                                '${item.quantity}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              IconButton(
                                onPressed: item.quantity >= CartItem.maxQuantity
                                    ? null
                                    : () => context
                                          .read<CartProvider>()
                                          .increase(item),
                                icon: const Icon(Icons.add_circle),
                                color: AppColors.brown,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: box.maxHeight * 0.7),
                    child: SingleChildScrollView(child: _panel(cart, rewards)),
                  ),
                ],
              ),
            ),
    );
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('🛒', style: TextStyle(fontSize: 64)),
          SizedBox(height: 8),
          Text(
            'Giỏ hàng đang trống',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.dark,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Hãy chọn món ở tab Thực đơn',
            style: TextStyle(fontSize: 14, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
