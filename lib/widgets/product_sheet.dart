import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/cart_provider.dart';
import '../theme.dart';
import '../utils.dart';

/// Mở bảng chi tiết món: chọn size, số lượng, ghi chú rồi thêm vào giỏ.
Future<void> showProductSheet(BuildContext context, Product product) {
  final messenger = ScaffoldMessenger.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _ProductSheet(product: product, messenger: messenger),
  );
}

class _ProductSheet extends StatefulWidget {
  const _ProductSheet({required this.product, required this.messenger});

  final Product product;
  final ScaffoldMessengerState messenger;

  @override
  State<_ProductSheet> createState() => _ProductSheetState();
}

class _ProductSheetState extends State<_ProductSheet> {
  final _note = TextEditingController();
  String _size = 'S';
  int _qty = 1;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  int get _unitPrice =>
      widget.product.price + (widget.product.hasSize ? sizeExtra(_size) : 0);

  void _add() {
    final p = widget.product;
    context.read<CartProvider>().add(
      p,
      size: p.hasSize ? _size : null,
      note: _note.text.trim(),
      quantity: _qty,
    );
    final qty = _qty;
    Navigator.of(context).pop();
    widget.messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Đã thêm ${qty}x ${p.name} vào giỏ'),
          duration: const Duration(milliseconds: 1300),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.dark,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(p.icon, style: const TextStyle(fontSize: 38)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        p.description,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        p.priceText,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.brown,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (p.hasSize) ...[
              const SizedBox(height: 20),
              const Text(
                'Chọn size',
                style: TextStyle(fontSize: 14, color: AppColors.dark),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: [
                    for (final s in sizeExtras.keys)
                      ButtonSegment<String>(
                        value: s,
                        label: Text(
                          sizeExtras[s] == 0
                              ? s
                              : '$s +${formatMoney(sizeExtras[s]!)}',
                        ),
                      ),
                  ],
                  selected: {_size},
                  onSelectionChanged: (v) => setState(() => _size = v.first),
                ),
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _note,
              decoration: const InputDecoration(
                hintText: 'Ghi chú cho món (ít đá, ít đường...)',
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                IconButton(
                  onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                  icon: const Icon(Icons.remove_circle_outline),
                  color: AppColors.dark,
                ),
                Text(
                  '$_qty',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  onPressed: _qty < CartItem.maxQuantity
                      ? () => setState(() => _qty++)
                      : null,
                  icon: const Icon(Icons.add_circle),
                  color: AppColors.brown,
                ),
              ],
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _add,
              child: Text('Thêm vào giỏ • ${formatMoney(_unitPrice * _qty)}'),
            ),
          ],
        ),
      ),
    );
  }
}
