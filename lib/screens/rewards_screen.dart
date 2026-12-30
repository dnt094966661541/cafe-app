import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/order_provider.dart';
import '../providers/rewards_provider.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/toast.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  Future<void> _redeem(
    BuildContext context,
    RewardOption option,
    int earned,
  ) async {
    final error = await context.read<RewardsProvider>().redeem(option, earned);
    showNotice(
      error ??
          'Đã đổi ${option.points} điểm lấy voucher giảm ${formatMoney(option.amount)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final earned = context.watch<OrderProvider>().points;
    final rewards = context.watch<RewardsProvider>();
    final available = rewards.available(earned);
    final vouchers = rewards.vouchers;

    return Scaffold(
      appBar: AppBar(title: const Text('Đổi điểm & voucher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Điểm hiện có
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.brown,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Điểm có thể đổi',
                  style: TextStyle(fontSize: 14, color: AppColors.cream),
                ),
                const SizedBox(height: 4),
                Text(
                  '$available điểm',
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tổng điểm đã tích lũy: $earned (dùng để xét hạng, không bị trừ khi đổi)',
                  style: const TextStyle(fontSize: 12, color: AppColors.cream),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          const Text(
            'Đổi điểm',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.dark,
            ),
          ),
          const SizedBox(height: 8),
          for (final opt in rewardOptions)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  const Icon(Icons.card_giftcard, color: AppColors.brown),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Voucher giảm ${formatMoney(opt.amount)}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.text,
                          ),
                        ),
                        Text(
                          '${opt.points} điểm • đơn từ ${formatMoney(voucherMinSubtotal)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonal(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(64, 40),
                    ),
                    onPressed: available >= opt.points
                        ? () => _redeem(context, opt, earned)
                        : null,
                    child: const Text('Đổi'),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 12),
          const Text(
            'Voucher của tôi',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.dark,
            ),
          ),
          const SizedBox(height: 8),
          if (vouchers.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Bạn chưa có voucher nào. Hoàn thành đơn hàng để tích điểm!',
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            ),
          for (final v in vouchers)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: v.used ? const Color(0xFFF1EEEA) : AppColors.cream,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: v.used ? AppColors.line : AppColors.brown,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.confirmation_number_outlined,
                    color: v.used ? AppColors.muted : AppColors.brown,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      v.label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: v.used ? AppColors.muted : AppColors.text,
                      ),
                    ),
                  ),
                  Text(
                    v.used ? 'Đã dùng' : 'Chưa dùng',
                    style: TextStyle(
                      fontSize: 12,
                      color: v.used ? AppColors.muted : AppColors.success,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
