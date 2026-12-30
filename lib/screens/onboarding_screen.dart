import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../theme.dart';

class _Slide {
  const _Slide(this.icon, this.title, this.desc);

  final String icon;
  final String title;
  final String desc;
}

const _slides = [
  _Slide(
    '☕',
    'Đặt món dễ dàng',
    'Chọn đồ uống yêu thích ngay trên điện thoại, không cần xếp hàng chờ gọi món.',
  ),
  _Slide(
    '🧾',
    'Theo dõi đơn hàng',
    'Biết ngay đơn của bạn đang được pha chế hay đã sẵn sàng để nhận.',
  ),
  _Slide(
    '📊',
    'Quản lý quán tiện lợi',
    'Chủ quán quản lý thực đơn và đơn hàng của quán trong cùng một ứng dụng.',
  ),
];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  bool get _isLast => _page == _slides.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish() => context.read<AuthProvider>().completeOnboarding();

  void _next() {
    if (_isLast) {
      _finish();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            children: [
              SizedBox(
                height: 48,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _isLast
                      ? const SizedBox.shrink()
                      : TextButton(
                          onPressed: _finish,
                          child: const Text(
                            'Bỏ qua',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        ),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (_, i) {
                    final s = _slides[i];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 180,
                          height: 180,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppColors.cream,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            s.icon,
                            style: const TextStyle(fontSize: 84),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          s.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: AppColors.dark,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          s.desc,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            height: 1.4,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_slides.length, (i) {
                  final active = i == _page;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 22 : 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: active ? AppColors.brown : AppColors.border,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _next,
                child: Text(_isLast ? 'Bắt đầu' : 'Tiếp tục'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
