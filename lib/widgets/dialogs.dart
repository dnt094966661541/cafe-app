import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../theme.dart';

/// Hộp thoại đổi họ tên. Trả về tên mới, hoặc null nếu hủy.
class EditNameDialog extends StatefulWidget {
  const EditNameDialog({super.key, required this.initial});

  final String initial;

  @override
  State<EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<EditNameDialog> {
  late final TextEditingController _c = TextEditingController(
    text: widget.initial,
  );
  String _error = '';

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _save() {
    final name = _c.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Vui lòng nhập họ tên');
      return;
    }
    if (name.length > 40) {
      setState(() => _error = 'Họ tên tối đa 40 ký tự');
      return;
    }
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Đổi họ tên'),
      content: TextField(
        controller: _c,
        autofocus: true,
        decoration: InputDecoration(
          hintText: 'Nguyễn Văn A',
          errorText: _error.isEmpty ? null : _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        TextButton(onPressed: _save, child: const Text('Lưu')),
      ],
    );
  }
}

/// Hộp thoại đổi mật khẩu. Trả về true nếu đổi thành công.
class ChangePasswordDialog extends StatefulWidget {
  const ChangePasswordDialog({super.key});

  @override
  State<ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<ChangePasswordDialog> {
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String _error = '';

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_old.text.isEmpty) {
      setState(() => _error = 'Vui lòng nhập mật khẩu hiện tại');
      return;
    }
    if (_new.text.length < 6) {
      setState(() => _error = 'Mật khẩu mới phải có ít nhất 6 ký tự');
      return;
    }
    if (_new.text != _confirm.text) {
      setState(() => _error = 'Mật khẩu nhập lại không khớp');
      return;
    }

    setState(() {
      _error = '';
      _busy = true;
    });
    final result = await context.read<AuthProvider>().changePassword(
      _old.text,
      _new.text,
    );
    if (!mounted) return;

    if (result.success) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _busy = false;
        _error = result.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Đổi mật khẩu'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _old,
              obscureText: true,
              decoration: const InputDecoration(hintText: 'Mật khẩu hiện tại'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _new,
              obscureText: true,
              decoration: const InputDecoration(
                hintText: 'Mật khẩu mới (≥ 6 ký tự)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _confirm,
              obscureText: true,
              decoration: const InputDecoration(
                hintText: 'Nhập lại mật khẩu mới',
              ),
            ),
            if (_error.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _error,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.error,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        TextButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Đổi'),
        ),
      ],
    );
  }
}

class ReviewResult {
  const ReviewResult(this.stars, this.text);

  final int stars;
  final String text;
}

/// Hộp thoại đánh giá đơn hàng. Trả về ReviewResult, hoặc null nếu để sau.
class ReviewDialog extends StatefulWidget {
  const ReviewDialog({super.key, required this.orderCode});

  final String orderCode;

  @override
  State<ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<ReviewDialog> {
  final _text = TextEditingController();
  int _stars = 5;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Đánh giá đơn ${widget.orderCode}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  iconSize: 30,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                  onPressed: () => setState(() => _stars = i),
                  icon: Icon(
                    i <= _stars ? Icons.star : Icons.star_border,
                    color: AppColors.warning,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _text,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'Nhận xét của bạn (không bắt buộc)',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Để sau'),
        ),
        TextButton(
          onPressed: () =>
              Navigator.pop(context, ReviewResult(_stars, _text.text)),
          child: const Text('Gửi'),
        ),
      ],
    );
  }
}
