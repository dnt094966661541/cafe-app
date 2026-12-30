import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/coupons_provider.dart';
import '../theme.dart';
import '../widgets/toast.dart';

class OwnerCouponsScreen extends StatelessWidget {
  const OwnerCouponsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final coupons = context.watch<CouponsProvider>().all;

    return Scaffold(
      appBar: AppBar(title: const Text('Mã giảm giá')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.brown,
        foregroundColor: Colors.white,
        onPressed: () => showDialog<void>(
          context: context,
          builder: (_) => const _CouponForm(),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Thêm mã'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          const Text(
            'Bật công tắc để khách dùng được mã, tắt để ngừng áp dụng. '
            'Đơn đã đặt trước đó không bị ảnh hưởng.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 10),
          for (final c in coupons)
            Opacity(
              opacity: c.active ? 1 : 0.55,
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.local_offer_outlined,
                      color: AppColors.brown,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.code,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.text,
                            ),
                          ),
                          Text(
                            c.description,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: c.active,
                      onChanged: (v) {
                        context.read<CouponsProvider>().setActive(c, v);
                        showNotice(
                          v ? 'Đã bật mã ${c.code}' : 'Đã tắt mã ${c.code}',
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CouponForm extends StatefulWidget {
  const _CouponForm();

  @override
  State<_CouponForm> createState() => _CouponFormState();
}

class _CouponFormState extends State<_CouponForm> {
  final _code = TextEditingController();
  final _value = TextEditingController();
  final _min = TextEditingController();
  final _max = TextEditingController();
  bool _percent = true;
  bool _busy = false;
  String _error = '';

  @override
  void dispose() {
    _code.dispose();
    _value.dispose();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  /// Ô để trống được hiểu là 0; nhập sai trả về null.
  int? _parse(String s) {
    final t = s.trim().replaceAll('.', '');
    return t.isEmpty ? 0 : int.tryParse(t);
  }

  Future<void> _save() async {
    if (_busy) return;

    final value = int.tryParse(_value.text.trim().replaceAll('.', ''));
    final min = _parse(_min.text);
    final max = _parse(_max.text);

    if (value == null) {
      setState(() => _error = 'Vui lòng nhập mức giảm hợp lệ');
      return;
    }
    if (min == null || max == null) {
      setState(() => _error = 'Đơn tối thiểu và mức giảm tối đa phải là số');
      return;
    }

    final code = _code.text.trim().toUpperCase();
    setState(() {
      _error = '';
      _busy = true;
    });

    final err = await context.read<CouponsProvider>().add(
      code: code,
      percent: _percent,
      value: value,
      minSubtotal: min,
      maxDiscount: max,
    );
    if (!mounted) return;

    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }
    Navigator.pop(context);
    showNotice('Đã thêm mã $code');
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Thêm mã giảm giá'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _code,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(hintText: 'Mã (ví dụ HE2026)'),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment<bool>(value: true, label: Text('Giảm %')),
                  ButtonSegment<bool>(value: false, label: Text('Giảm tiền')),
                ],
                selected: {_percent},
                onSelectionChanged: (v) => setState(() => _percent = v.first),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _value,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: _percent
                    ? 'Phần trăm giảm (1-50)'
                    : 'Số tiền giảm (đồng)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _min,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                hintText: 'Đơn tối thiểu (để trống nếu không có)',
              ),
            ),
            if (_percent) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _max,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: 'Giảm tối đa (để trống nếu không giới hạn)',
                ),
              ),
            ],
            if (_error.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  _error,
                  style: const TextStyle(fontSize: 13, color: AppColors.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        TextButton(
          onPressed: _busy ? null : _save,
          child: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Thêm'),
        ),
      ],
    );
  }
}
