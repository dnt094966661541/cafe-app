import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/app_text_field.dart';
import '../widgets/toast.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialPhone = ''});

  final String initialPhone;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _phone = TextEditingController(text: widget.initialPhone);
  final _code = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _codeSent = false;
  bool _hiddenNew = true;
  bool _hiddenConfirm = true;
  bool _busy = false;
  String _error = '';
  String? _demoCode;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final phone = _phone.text.trim();
    if (!isValidPhone(phone)) {
      setState(() => _error = 'Số điện thoại không hợp lệ (ví dụ: 0901234567)');
      return;
    }

    setState(() {
      _error = '';
      _busy = true;
    });

    final result = await context.read<AuthProvider>().requestPasswordReset(
      phone,
    );
    if (!mounted) return;
    setState(() => _busy = false);

    if (!result.success) {
      setState(() => _error = result.message);
      return;
    }

    setState(() {
      _codeSent = true;
      _demoCode = result.demoCode;
    });
    showNotice(result.message);
  }

  Future<void> _reset() async {
    final phone = _phone.text.trim();
    final code = _code.text.trim();
    final newPass = _newPassword.text;
    final confirmPass = _confirmPassword.text;

    if (code.length != 6) {
      setState(() => _error = 'Mã xác nhận gồm 6 chữ số');
      return;
    }
    if (newPass.length < 6) {
      setState(() => _error = 'Mật khẩu mới phải có ít nhất 6 ký tự');
      return;
    }
    if (newPass != confirmPass) {
      setState(() => _error = 'Mật khẩu nhập lại không khớp');
      return;
    }

    setState(() {
      _error = '';
      _busy = true;
    });

    final result = await context.read<AuthProvider>().resetPassword(
      phone,
      code,
      newPass,
    );
    if (!mounted) return;
    setState(() => _busy = false);

    if (!result.success) {
      setState(() => _error = result.message);
      return;
    }

    showNotice('Đặt lại mật khẩu thành công, vui lòng đăng nhập lại');
    Navigator.of(context).pop(normalizePhone(phone));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quên mật khẩu')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _codeSent ? 'Đặt lại mật khẩu' : 'Khôi phục tài khoản',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: AppColors.dark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _codeSent
                    ? 'Nhập mã xác nhận 6 số và mật khẩu mới cho số ${_phone.text.trim()}'
                    : 'Nhập số điện thoại đã đăng ký để nhận mã xác nhận OTP',
                style: const TextStyle(fontSize: 14, color: AppColors.muted),
              ),
              const SizedBox(height: 24),
              if (!_codeSent) ...[
                AppTextField(
                  label: 'Số điện thoại',
                  controller: _phone,
                  hint: '0901234567',
                  keyboardType: TextInputType.phone,
                  maxLength: 12,
                ),
              ] else ...[
                if (_demoCode != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Mã xác nhận OTP (chế độ demo, hiệu lực 5 phút):',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _demoCode!,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 4,
                                color: AppColors.brown,
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                _code.text = _demoCode!;
                                setState(() => _error = '');
                              },
                              child: const Text('Điền nhanh'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                AppTextField(
                  label: 'Mã xác nhận (6 số)',
                  controller: _code,
                  hint: '123456',
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Mật khẩu mới',
                  controller: _newPassword,
                  hint: 'Ít nhất 6 ký tự',
                  obscure: _hiddenNew,
                  suffix: IconButton(
                    icon: Icon(
                      _hiddenNew ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () => setState(() => _hiddenNew = !_hiddenNew),
                  ),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Nhập lại mật khẩu mới',
                  controller: _confirmPassword,
                  hint: 'Nhập giống mật khẩu mới',
                  obscure: _hiddenConfirm,
                  suffix: IconButton(
                    icon: Icon(
                      _hiddenConfirm ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () =>
                        setState(() => _hiddenConfirm = !_hiddenConfirm),
                  ),
                ),
              ],
              if (_error.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  _error,
                  style: const TextStyle(fontSize: 13, color: AppColors.error),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _busy ? null : (_codeSent ? _reset : _sendCode),
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : Text(_codeSent ? 'Đặt lại mật khẩu' : 'Gửi mã xác nhận'),
              ),
              if (_codeSent) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                              _codeSent = false;
                              _demoCode = null;
                              _code.clear();
                              _error = '';
                            }),
                      child: const Text('Đổi số điện thoại'),
                    ),
                    TextButton(
                      onPressed: _busy ? null : _sendCode,
                      child: const Text('Gửi lại mã'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
