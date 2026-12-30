import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/coupons_provider.dart';
import 'providers/favorites_provider.dart';
import 'providers/menu_provider.dart';
import 'providers/nav_provider.dart';
import 'providers/notifications_provider.dart';
import 'providers/order_provider.dart';
import 'providers/rewards_provider.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';
import 'screens/owner_shell.dart';
import 'screens/welcome_screen.dart';
import 'services/api_client.dart';
import 'services/push_service.dart';
import 'theme.dart';
import 'widgets/toast.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PushService.instance.init(); // Firebase (bỏ qua nếu chưa cấu hình)
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..load()),
        ChangeNotifierProvider(create: (_) => MenuProvider()..refresh()),
        ChangeNotifierProvider(create: (_) => NavProvider()),

        // Các provider dưới đây phụ thuộc tài khoản đang đăng nhập.
        ChangeNotifierProxyProvider<AuthProvider, CouponsProvider>(
          create: (_) => CouponsProvider(),
          update: (_, auth, previous) =>
              previous!..setUser(auth.phone, auth.isOwner),
        ),
        ChangeNotifierProxyProvider<AuthProvider, NotificationsProvider>(
          create: (_) => NotificationsProvider(onNew: showNotice),
          update: (_, auth, previous) => previous!..setUser(auth.phone),
        ),
        ChangeNotifierProxyProvider<AuthProvider, RewardsProvider>(
          create: (_) => RewardsProvider(),
          update: (_, auth, previous) => previous!..setUser(auth.phone),
        ),
        ChangeNotifierProxyProvider<AuthProvider, FavoritesProvider>(
          create: (_) => FavoritesProvider(),
          update: (_, auth, previous) => previous!..setUser(auth.phone),
        ),
        ChangeNotifierProxyProvider2<AuthProvider, MenuProvider, CartProvider>(
          create: (_) => CartProvider(),
          update: (_, auth, menu, previous) => previous!
            ..setUser(auth.phone)
            ..syncMenu(menu.allProducts, menu.ready),
        ),
        ChangeNotifierProxyProvider<AuthProvider, OrderProvider>(
          create: (_) => OrderProvider(),
          update: (_, auth, previous) =>
              previous!..setUser(auth.phone, auth.isOwner),
        ),
      ],
      child: const CafeApp(),
    ),
  );
}

class CafeApp extends StatelessWidget {
  const CafeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cà Phê App',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      scaffoldMessengerKey: messengerKey,
      builder: (context, child) =>
          SyncRunner(child: child ?? const SizedBox.shrink()),
      home: const AppRoot(),
    );
  }
}

/// Chạy nền: cứ vài giây hỏi máy chủ để cập nhật đơn hàng, thông báo, thực đơn...
/// (khi có Server thật có thể thay bằng thông báo đẩy). Đồng thời báo khi mất hoặc có lại kết nối.
class SyncRunner extends StatefulWidget {
  const SyncRunner({super.key, required this.child});

  final Widget child;

  @override
  State<SyncRunner> createState() => _SyncRunnerState();
}

class _SyncRunnerState extends State<SyncRunner> with WidgetsBindingObserver {
  Timer? _timer;
  bool _busy = false;
  bool _wasOnline = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ApiClient.instance.online.addListener(_onOnlineChanged);
    // Có thông báo đẩy đến lúc đang mở app thì làm mới dữ liệu ngay, không chờ vòng 4 giây.
    PushService.instance.onMessage = _tick;
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    ApiClient.instance.online.removeListener(_onOnlineChanged);
    PushService.instance.onMessage = null;
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _tick();
  }

  void _onOnlineChanged() {
    final online = ApiClient.instance.online.value;
    if (online == _wasOnline) return;
    _wasOnline = online;
    showNotice(
      online
          ? 'Đã kết nối lại máy chủ'
          : 'Mất kết nối máy chủ. Ứng dụng sẽ tự thử lại.',
      duration: const Duration(seconds: 3),
    );
  }

  Future<void> _tick() async {
    if (_busy || !mounted) return;

    final auth = context.read<AuthProvider>();
    if (!auth.loaded) return;

    final menu = context.read<MenuProvider>();
    final orders = context.read<OrderProvider>();
    final notices = context.read<NotificationsProvider>();
    final rewards = context.read<RewardsProvider>();
    final coupons = context.read<CouponsProvider>();

    _busy = true;
    try {
      await menu.refresh();
      if (auth.isSignedIn) {
        await Future.wait([
          orders.refresh(),
          notices.refresh(),
          rewards.refresh(),
          coupons.refresh(),
        ]);
      }
    } catch (_) {
      // Một lần đồng bộ lỗi không được làm ứng dụng dừng; lần sau thử lại.
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Chọn màn hình gốc theo trạng thái:
/// chủ quán -> khung quản lý; khách -> tab chính;
/// chưa đăng nhập: đã xem onboarding -> Welcome, chưa -> Onboarding.
class AppRoot extends StatelessWidget {
  const AppRoot({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (auth.isSignedIn) {
      return auth.isOwner ? const OwnerShell() : const MainShell();
    }
    if (auth.onboardingDone) return const WelcomeScreen();
    return const OnboardingScreen();
  }
}
