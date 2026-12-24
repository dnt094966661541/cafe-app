import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/nav_provider.dart';
import '../theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _signOut(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final cart = context.read<CartProvider>();
    final nav = context.read<NavProvider>();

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

    cart.clear();
    nav.setIndex(0);
    await auth.signOut(); // AppRoot tự quay về màn hình Welcome
  }

  @override
  Widget build(BuildContext context) {
    final phone = context.watch<AuthProvider>().phone;

    return Scaffold(
      appBar: AppBar(title: const Text('Tài khoản')),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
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
              phone,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color.fromARGB(255, 242, 229, 49),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Khách hàng',
              style: TextStyle(fontSize: 14, color: AppColors.muted),
            ),
            const SizedBox(height: 32),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error, width: 1.5),
              ),
              onPressed: () => _signOut(context),
              child: const Text('Đăng xuất'),
            ),
            const Spacer(),
            const Text(
              'Cà Phê App • Phiên bản 1.0',
              style: TextStyle(fontSize: 12, color: Color(0xFFB8A898)),
            ),
          ],
        ),
      ),
    );
  }
}
