import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/menu_provider.dart';
import '../theme.dart';
import '../widgets/product_form_dialog.dart';
import '../widgets/toast.dart';

class OwnerMenuScreen extends StatelessWidget {
  const OwnerMenuScreen({super.key});

  Widget _tile(BuildContext context, Product p) {
    return Opacity(
      opacity: p.available ? 1 : 0.55,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(p.icon, style: const TextStyle(fontSize: 26)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.text,
                    ),
                  ),
                  Text(
                    p.available ? p.priceText : '${p.priceText}  •  Hết hàng',
                    style: TextStyle(
                      fontSize: 13,
                      color: p.available ? AppColors.brown : AppColors.error,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Sửa món',
              icon: const Icon(Icons.edit_outlined, color: AppColors.dark),
              onPressed: () => showProductForm(context, product: p),
            ),
            Switch(
              value: p.available,
              onChanged: (v) {
                context.read<MenuProvider>().setAvailable(p, v);
                showNotice(
                  v
                      ? '${p.name} đã mở bán lại'
                      : '${p.name} tạm hết hàng, khách sẽ không thấy món này',
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final menu = context.watch<MenuProvider>();
    final all = menu.allProducts;
    final categories = menu.categories.where((c) => c.id != 0);

    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý thực đơn')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.brown,
        foregroundColor: Colors.white,
        onPressed: () => showProductForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Thêm món'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          const Text(
            'Bật công tắc để mở bán, tắt để báo hết hàng (khách sẽ không thấy món).',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 8),
          for (final c in categories) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 10, 0, 8),
              child: Text(
                c.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.dark,
                ),
              ),
            ),
            for (final p in all.where((p) => p.categoryId == c.id))
              _tile(context, p),
          ],
        ],
      ),
    );
  }
}
