import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_client.dart';
import '../services/push_service.dart';
import '../utils.dart';
import '../widgets/toast.dart';

class AuthResult {
  const AuthResult(this.success, this.message);

  final bool success;
  final String message;
}

/// Giữ trạng thái đăng nhập (token, vai trò, họ tên) và onboarding.
class AuthProvider extends ChangeNotifier {
  AuthProvider() {
    _api.onUnauthorized = _onExpired;
  }

  final ApiClient _api = ApiClient.instance;

  static const _tokenKey = 'auth_token';
  static const _phoneKey = 'user_phone';
  static const _nameKey = 'user_name';
  static const _ownerKey = 'user_is_owner';
  static const _onboardingKey = 'onboarding_done';

  bool loaded = false;
  bool onboardingDone = false;
  String phone = '';
  String fullName = '';
  bool isOwner = false;

  bool get isSignedIn => phone.isNotEmpty;
  String get displayName => fullName.isNotEmpty ? fullName : phone;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    final savedPhone = prefs.getString(_phoneKey) ?? '';

    if (token == null || savedPhone.isEmpty) {
      _api.token = null;
      phone = '';
      fullName = '';
      isOwner = false;
    } else {
      _api.token = token;
      phone = savedPhone;
      fullName = prefs.getString(_nameKey) ?? '';
      isOwner = prefs.getBool(_ownerKey) ?? false;
    }
    onboardingDone = prefs.getBool(_onboardingKey) ?? false;
    loaded = true;
    notifyListeners();

    if (isSignedIn) PushService.instance.register();
  }

  Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, true);
    onboardingDone = true;
    notifyListeners();
  }

  Future<void> _saveSession(Map<String, dynamic> data) async {
    final token = data['token'] as String;
    final newPhone = data['phone'] as String;
    final name = data['fullName'] as String? ?? '';
    final owner = (data['role'] as String?) == 'Owner';

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_phoneKey, newPhone);
    await prefs.setString(_nameKey, name);
    await prefs.setBool(_ownerKey, owner);

    // Phải gán token trước khi báo thay đổi để các provider khác gọi API được ngay.
    _api.token = token;
    phone = newPhone;
    fullName = name;
    isOwner = owner;
    notifyListeners();

    PushService.instance.register(); // nhận thông báo đẩy trên thiết bị này
  }

  Future<AuthResult> signIn(String phoneNumber, String password) async {
    try {
      final data = await _api.post('/api/auth/login', {
        'phone': normalizePhone(phoneNumber),
        'password': password,
      });
      await _saveSession(data as Map<String, dynamic>);
      return const AuthResult(true, 'Đăng nhập thành công');
    } on ApiException catch (e) {
      return AuthResult(false, e.message);
    }
  }

  /// Đăng ký thành công thì tự đăng nhập luôn.
  Future<AuthResult> signUp(
    String name,
    String phoneNumber,
    String password,
  ) async {
    try {
      final data = await _api.post('/api/auth/register', {
        'fullName': name.trim(),
        'phone': normalizePhone(phoneNumber),
        'password': password,
      });
      await _saveSession(data as Map<String, dynamic>);
      return const AuthResult(true, 'Đăng ký thành công');
    } on ApiException catch (e) {
      return AuthResult(false, e.message);
    }
  }

  /// Trả về null nếu thành công, ngược lại trả về thông báo lỗi.
  Future<String?> updateName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Vui lòng nhập họ tên';
    try {
      await _api.put('/api/auth/profile', {'fullName': trimmed});
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_nameKey, trimmed);
      fullName = trimmed;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<AuthResult> changePassword(
    String oldPassword,
    String newPassword,
  ) async {
    try {
      await _api.post('/api/auth/change-password', {
        'oldPassword': oldPassword,
        'newPassword': newPassword,
      });
      return const AuthResult(true, 'Đổi mật khẩu thành công');
    } on ApiException catch (e) {
      return AuthResult(false, e.message);
    }
  }

  /// Yêu cầu mã OTP đặt lại mật khẩu (môi trường demo trả về demoCode).
  Future<({bool success, String message, String? demoCode})>
  requestPasswordReset(String phoneNumber) async {
    try {
      final data = await _api.post('/api/auth/forgot-password', {
        'phone': normalizePhone(phoneNumber),
      });
      final map = data as Map<String, dynamic>;
      return (
        success: true,
        message: map['message'] as String? ?? 'Đã gửi mã xác nhận',
        demoCode: map['demoCode'] as String?,
      );
    } on ApiException catch (e) {
      return (success: false, message: e.message, demoCode: null);
    }
  }

  Future<AuthResult> resetPassword(
    String phoneNumber,
    String code,
    String newPassword,
  ) async {
    try {
      await _api.post('/api/auth/reset-password', {
        'phone': normalizePhone(phoneNumber),
        'code': code.trim(),
        'newPassword': newPassword,
      });
      return const AuthResult(true, 'Đặt lại mật khẩu thành công');
    } on ApiException catch (e) {
      return AuthResult(false, e.message);
    }
  }

  /// [unregister] = false khi token đã hết hạn (không gọi được máy chủ nữa).
  Future<void> signOut({bool unregister = true}) async {
    if (unregister) await PushService.instance.unregister();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_phoneKey);
    await prefs.remove(_nameKey);
    await prefs.remove(_ownerKey);
    _api.token = null;
    phone = '';
    fullName = '';
    isOwner = false;
    notifyListeners();
  }

  void _onExpired() {
    if (!isSignedIn) return;
    showNotice('Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại');
    signOut(unregister: false);
  }
}
