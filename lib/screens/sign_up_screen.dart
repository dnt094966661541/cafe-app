import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/app_text_field.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String _error = '';

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    final pass = _password.text;

    if (name.isEmpty) {
      setState(() => _error = 'Vui lòng nhập họ tên');
      return;
    }
    if (!isValidPhone(phone)) {
      setState(() => _error = 'Số điện thoại không hợp lệ (ví dụ: 0901234567)');
      return;
    }
    if (pass.length < 6) {
      setState(() => _error = 'Mật khẩu phải có ít nhất 6 ký tự');
      return;
    }
    if (pass != _confirm.text) {
      setState(() => _error = 'Mật khẩu nhập lại không khớp');
      return;
    }

    setState(() {
      _error = '';
      _busy = true;
    });

    final messenger = ScaffoldMessenger.of(context);
    final result = await context.read<AuthProvider>().signUp(name, phone, pass);
    if (!mounted) return;
    setState(() => _busy = false);

    if (!result.success) {
      setState(() => _error = result.message);
      return;
    }

    // Đăng ký thành công đã tự đăng nhập: đóng các trang phủ phía trên.
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Đăng ký thành công! Chào $name'),
          duration: const Duration(milliseconds: 2000),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.dark,
        ),
      );
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đăng ký')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 28, 28, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tạo tài khoản',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: AppColors.dark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Chỉ mất vài giây để bắt đầu đặt món',
                style: TextStyle(fontSize: 14, color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              AppTextField(
                label: 'Họ và tên',
                controller: _name,
                hint: 'Nguyễn Văn A',
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Số điện thoại',
                controller: _phone,
                hint: '0901234567',
                keyboardType: TextInputType.phone,
                maxLength: 12,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Mật khẩu',
                controller: _password,
                hint: 'Ít nhất 6 ký tự',
                obscure: true,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Nhập lại mật khẩu',
                controller: _confirm,
                hint: 'Nhập lại mật khẩu',
                obscure: true,
              ),
              if (_error.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  _error,
                  style: const TextStyle(fontSize: 13, color: AppColors.error),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Đăng ký'),
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Đã có tài khoản? Đăng nhập'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
