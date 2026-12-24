class AuthResult {
  const AuthResult(this.success, this.message);
  final bool success;
  final String message;
}

abstract class AuthService {
  Future<AuthResult> signIn(String phone, String password);
  Future<AuthResult> signUp(String fullName, String phone, String password);
}

/// Đăng nhập GIẢ LẬP (chưa có API). Tuần sau thay bằng gọi API.
class MockAuthService implements AuthService {
  static final Map<String, String> _users = {'0901234567': '123456'};

  @override
  Future<AuthResult> signIn(String phone, String password) async {
    await Future.delayed(const Duration(milliseconds: 600));
    if (_users[phone] == password) {
      return const AuthResult(true, 'Đăng nhập thành công');
    }
    return const AuthResult(false, 'Số điện thoại hoặc mật khẩu không đúng');
  }

  @override
  Future<AuthResult> signUp(
      String fullName, String phone, String password) async {
    await Future.delayed(const Duration(milliseconds: 600));
    if (_users.containsKey(phone)) {
      return const AuthResult(false, 'Số điện thoại này đã được đăng ký');
    }
    _users[phone] = password;
    return const AuthResult(true, 'Đăng ký thành công');
  }
}