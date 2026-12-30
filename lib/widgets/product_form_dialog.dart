import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/menu_provider.dart';
import '../theme.dart';
import 'toast.dart';

/// Hộp thoại thêm món (product == null) hoặc sửa món.
Future<void> showProductForm(BuildContext context, {Product? product}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _ProductForm(product: product),
  );
}

class _ProductForm extends StatefulWidget {
  const _ProductForm({this.product});

  final Product? product;

  @override
  State<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<_ProductForm> {
  late final TextEditingController _name = TextEditingController(
    text: widget.product?.name ?? '',
  );
  late final TextEditingController _desc = TextEditingController(
    text: widget.product?.description ?? '',
  );
  late final TextEditingController _price = TextEditingController(
    text: widget.product == null ? '' : widget.product!.price.toString(),
  );
  late int _category = widget.product?.categoryId ?? 1;
  String _error = '';
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;

    final price = int.tryParse(_price.text.trim().replaceAll('.', ''));
    if (price == null) {
      setState(() => _error = 'Vui lòng nhập giá hợp lệ (số nguyên)');
      return;
    }

    final editing = widget.product != null;
    setState(() {
      _error = '';
      _busy = true;
    });

    final err = await context.read<MenuProvider>().saveProduct(
      id: widget.product?.id,
      categoryId: _category,
      name: _name.text,
      description: _desc.text,
      price: price,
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
    showNotice(editing ? 'Đã lưu thay đổi' : 'Đã thêm món mới');
  }

  @override
  Widget build(BuildContext context) {
    final categories = context
        .read<MenuProvider>()
        .categories
        .where((c) => c.id != 0)
        .toList();

    return AlertDialog(
      title: Text(widget.product == null ? 'Thêm món mới' : 'Sửa món'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _name,
              decoration: const InputDecoration(hintText: 'Tên món'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _desc,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Mô tả ngắn (không bắt buộc)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _price,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                hintText: 'Giá (đồng), ví dụ 35000',
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Nhóm',
              style: TextStyle(fontSize: 13, color: AppColors.dark),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final c in categories)
                  ChoiceChip(
                    label: Text(c.name),
                    selected: _category == c.id,
                    onSelected: (_) => setState(() => _category = c.id),
                    selectedColor: AppColors.cream,
                    showCheckmark: false,
                  ),
              ],
            ),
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
              : const Text('Lưu'),
        ),
      ],
    );
  }
}
