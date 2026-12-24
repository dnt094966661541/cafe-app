/// Số điện thoại VN: 10 số bắt đầu bằng 0, hoặc +84 và 9 số.
final RegExp phoneRegex = RegExp(r'^(0|\+84)\d{9}$');

/// 25000 -> "25.000đ"
String formatMoney(num value) {
  final s = value.round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final fromEnd = s.length - i;
    buf.write(s[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) buf.write('.');
  }
  return '${buf}đ';
}