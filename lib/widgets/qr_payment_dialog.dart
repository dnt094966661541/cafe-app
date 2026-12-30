import 'package:flutter/material.dart';

import '../config.dart';
import '../models/models.dart';
import '../theme.dart';
import '../utils.dart';

/// Hộp thoại hiển thị mã VietQR chuyển khoản cho đơn hàng.
Future<void> showQrPaymentDialog(BuildContext context, Order order) {
  final note = Uri.encodeComponent('CAFE ${order.code.replaceAll('#', '')}');
  final accountName = Uri.encodeComponent(kBankAccountName);
  final qrUrl =
      'https://img.vietqr.io/image/$kBankId-$kBankAccountNo-compact2.png'
      '?amount=${order.total}&addInfo=$note&accountName=$accountName';
  final transferNote = 'CAFE ${order.code.replaceAll('#', '')}';

  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Chuyển khoản QR • ${order.code}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Image.network(
                qrUrl,
                width: 220,
                height: 260,
                fit: BoxFit.contain,
                loadingBuilder: (_, child, progress) {
                  if (progress == null) return child;
                  return const SizedBox(
                    width: 220,
                    height: 220,
                    child: Center(child: CircularProgressIndicator()),
                  );
                },
                errorBuilder: (_, _, _) => const SizedBox(
                  width: 220,
                  height: 160,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.qr_code_2, size: 64, color: AppColors.muted),
                      SizedBox(height: 8),
                      Text(
                        'Không tải được ảnh QR.\nVui lòng chuyển khoản theo thông tin bên dưới.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _infoRow('Ngân hàng', kBankName),
            _infoRow('Số tài khoản', kBankAccountNo),
            _infoRow('Chủ tài khoản', kBankAccountName),
            _infoRow('Nội dung CK', transferNote),
            _infoRow('Số tiền', formatMoney(order.total), highlight: true),
            const SizedBox(height: 8),
            const Text(
              'Sau khi chuyển khoản, quán sẽ kiểm tra và xác nhận thanh toán cho đơn của bạn.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Đã chuyển khoản / Đóng'),
        ),
      ],
    ),
  );
}

Widget _infoRow(String label, String value, {bool highlight = false}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.muted),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: highlight ? 15 : 13,
            fontWeight: highlight ? FontWeight.bold : FontWeight.w600,
            color: highlight ? AppColors.brown : AppColors.dark,
          ),
        ),
      ],
    ),
  );
}
