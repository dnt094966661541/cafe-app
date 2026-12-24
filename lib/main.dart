import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/menu_provider.dart';
import 'providers/nav_provider.dart';
import 'providers/order_provider.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/auth_service.dart';
import 'services/menu_service.dart';
import 'services/order_service.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [
        // Đổi Mock...Service thành service gọi API khi có Server.
        ChangeNotifierProvider(
            create: (_) => AuthProvider(MockAuthService())..load()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(
            create: (_) => OrderProvider(MockOrderService())),
        ChangeNotifierProvider(
            create: (_) => MenuProvider(MockMenuService())),
        ChangeNotifierProvider(create: (_) => NavProvider()),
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
      home: const AppRoot(),
    );
  }
}

/// Chọn màn hình gốc theo trạng thái:
/// đã đăng nhập -> tab chính; đã xem onboarding -> Welcome; còn lại -> Onboarding.
class AppRoot extends StatelessWidget {
  const AppRoot({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (auth.isSignedIn) return const MainShell();
    if (auth.onboardingDone) return const WelcomeScreen();
    return const OnboardingScreen();
  }
}