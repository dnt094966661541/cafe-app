import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/menu_provider.dart';
import '../providers/nav_provider.dart';
import '../providers/order_provider.dart';
import '../theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/toast.dart';
import 'owner_coupons_screen.dart';

class OwnerProfileScreen extends StatelessWidget {
  const OwnerProfileScreen({super.key});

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

    menu.reset();
    nav.setIndex(0);
    await auth.signOut(); // AppRoot tự quay về màn hình Welcome
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final orders = context.watch<OrderProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Tài khoản chủ quán')),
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
              child: const Icon(
                Icons.storefront,
                size: 52,
                color: AppColors.brown,
              ),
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
              '${auth.phone}  •  Chủ quán',
              style: const TextStyle(fontSize: 14, color: AppColors.muted),
            ),
            const SizedBox(height: 24),
            Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: AppColors.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  SwitchListTile(
                    value: orders.autoProcess,
                    onChanged: (v) {
                      context.read<OrderProvider>().setAutoProcess(v);
                      showNotice(
                        v
                            ? 'Đã bật tự động xử lý đơn (mô phỏng)'
                            : 'Đã tắt tự động. Bạn tự xử lý đơn ở tab Đơn hàng',
                      );
                    },
                    title: const Text(
                      'Tự động xử lý đơn (mô phỏng)',
                      style: TextStyle(color: AppColors.text),
                    ),
                    subtitle: const Text(
                      'Bật: đơn của khách tự đổi trạng thái sau 8 và 20 giây. '
                      'Tắt để chủ quán tự nhận và hoàn thành đơn.',
                      style: TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.line),
                  ListTile(
                    leading: const Icon(
                      Icons.local_offer_outlined,
                      color: AppColors.brown,
                    ),
                    title: const Text(
                      'Mã giảm giá',
                      style: TextStyle(color: AppColors.text),
                    ),
                    subtitle: const Text(
                      'Thêm mã mới, bật hoặc tắt mã',
                      style: TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: AppColors.muted,
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const OwnerCouponsScreen(),
                      ),
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.line),
                  ListTile(
                    leading: const Icon(
                      Icons.badge_outlined,
                      color: AppColors.brown,
                    ),
                    title: const Text(
                      'Đổi họ tên',
                      style: TextStyle(color: AppColors.text),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: AppColors.muted,
                    ),
                    onTap: () => _editName(context),
                  ),
                  const Divider(height: 1, color: AppColors.line),
                  ListTile(
                    leading: const Icon(
                      Icons.lock_outline,
                      color: AppColors.brown,
                    ),
                    title: const Text(
                      'Đổi mật khẩu',
                      style: TextStyle(color: AppColors.text),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: AppColors.muted,
                    ),
                    onTap: () => _changePassword(context),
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
