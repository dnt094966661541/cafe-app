import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/auth_service.dart';

/// Giữ trạng thái đăng nhập và onboarding (tương đương Session + SignInViewModel).
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service);

  final AuthService _service;

  static const _phoneKey = 'user_phone';
  static const _onboardingKey = 'onboarding_done';

  bool loaded = false;
  bool onboardingDone = false;
  String phone = '';

  bool get isSignedIn => phone.isNotEmpty;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    phone = prefs.getString(_phoneKey) ?? '';
    onboardingDone = prefs.getBool(_onboardingKey) ?? false;
    loaded = true;
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, true);
    onboardingDone = true;
    notifyListeners();
  }

  Future<AuthResult> signIn(String phoneNumber, String password) async {
    final result = await _service.signIn(phoneNumber, password);
    if (result.success) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_phoneKey, phoneNumber);
      phone = phoneNumber;
      notifyListeners();
    }
    return result;
  }

  Future<AuthResult> signUp(
      String fullName, String phoneNumber, String password) {
    return _service.signUp(fullName, phoneNumber, password);
  }

  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_phoneKey);
    phone = '';
    notifyListeners();
  }
}