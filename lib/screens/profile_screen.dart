import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/menu_provider.dart';
import '../providers/nav_provider.dart';
import '../providers/order_provider.dart';
import '../providers/rewards_provider.dart';
import '../theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/toast.dart';
import 'rewards_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _editName(BuildContext context) async {
    final auth = context.read<AuthProvider>();

    final name = await showDialog<String>(
      context: context,
      builder: (_) => EditNameDialog(initial: auth.fullName),
    );
    if (name == null) return;

    final error = await auth.updateName(name);
    showNotice(error ?? 'Đã cập nhật họ tên');
  }

  Future<void> _changePassword(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => const ChangePasswordDialog(),
    );
    if (ok == true) showNotice('Đổi mật khẩu thành công');
  }

  Future<void> _signOut(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final nav = context.read<NavProvider>();
    final menu = context.read<MenuProvider>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đăng xuất'),
        content: const Text('Bạn có chắc muốn đăng xuất?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    // Giỏ hàng được lưu riêng cho từng tài khoản nên không xóa ở đây.
    menu.reset(); // xóa bộ lọc tìm kiếm, nhóm, yêu thích, sắp xếp
    nav.setIndex(0);
    await auth.signOut(); // AppRoot tự quay về màn hình Welcome
  }

  Widget _action(
    IconData icon,
    String text,
    VoidCallback onTap, {
    String? subtitle,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.brown),
      title: Text(text, style: const TextStyle(color: AppColors.text)),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
      trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final earned = context.watch<OrderProvider>().points;
    final rewards = context.watch<RewardsProvider>();
    final available = rewards.available(earned);

    final tier = tierFor(earned);
    final next = nextTier(earned);
    final progress = next == null
        ? 1.0
        : ((earned - tier.minPoints) / (next.minPoints - tier.minPoints)).clamp(
            0.0,
            1.0,
          );

    return Scaffold(
      appBar: AppBar(title: const Text('Tài khoản')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        child: Column(
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: AppColors.cream,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.person, size: 52, color: AppColors.brown),
            ),
            const SizedBox(height: 14),
            Text(
              auth.displayName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.dark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              auth.phone,
              style: const TextStyle(fontSize: 14, color: AppColors.muted),
            ),
            const SizedBox(height: 20),

            // Thẻ thành viên (hạng xét theo tổng điểm đã tích lũy)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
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
                        'Hạng ${tier.name}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.brown,
                        ),
                      ),
                      Text(
                        '$earned điểm tích lũy',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.dark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: AppColors.cream,
                      color: AppColors.brown,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    next == null
                        ? 'Bạn đã đạt hạng cao nhất'
                        : 'Còn ${next.minPoints - earned} điểm để lên hạng ${next.name}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    '10.000đ = 1 điểm (tính khi đơn hoàn thành)',
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: [
                  _action(
                    Icons.card_giftcard,
                    'Đổi điểm & voucher',
                    () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const RewardsScreen()),
                    ),
                    subtitle: 'Có thể đổi: $available điểm',
                  ),
                  const Divider(height: 1, color: AppColors.line),
                  _action(
                    Icons.badge_outlined,
                    'Đổi họ tên',
                    () => _editName(context),
                  ),
                  const Divider(height: 1, color: AppColors.line),
                  _action(
                    Icons.lock_outline,
                    'Đổi mật khẩu',
                    () => _changePassword(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error, width: 1.5),
              ),
              onPressed: () => _signOut(context),
              child: const Text('Đăng xuất'),
            ),
            const SizedBox(height: 24),
            const Text(
              'Cà Phê App • Phiên bản 1.5',
              style: TextStyle(fontSize: 12, color: Color(0xFFB8A898)),
            ),
          ],
        ),
      ),
    );
  }
}
