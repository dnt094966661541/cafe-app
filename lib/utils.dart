/// Chuẩn hóa số điện thoại: bỏ dấu cách, dấu chấm, gạch ngang; đổi +84 thành 0.
String normalizePhone(String input) {
  var s = input.replaceAll(RegExp(r'[\s.\-]'), '');
  if (s.startsWith('+84')) s = '0${s.substring(3)}';
  return s;
}

/// Số điện thoại hợp lệ: 10 số bắt đầu bằng 0 (hoặc +84 và 9 số).
bool isValidPhone(String input) =>
    RegExp(r'^0\d{9}$').hasMatch(normalizePhone(input));

/// 25000 -> "25.000đ"
String formatMoney(num value) {
  final s = value.round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final fromEnd = s.length - i;
    buf.write(s[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) buf.write('.');
  }
  return '$bufđ';
}

/// Bỏ dấu tiếng Việt và đổi về chữ thường: "Cà phê" -> "ca phe".
String removeDiacritics(String input) {
  const groups = {
    'a': 'àáạảãâầấậẩẫăằắặẳẵ',
    'e': 'èéẹẻẽêềếệểễ',
    'i': 'ìíịỉĩ',
    'o': 'òóọỏõôồốộổỗơờớợởỡ',
    'u': 'ùúụủũưừứựửữ',
    'y': 'ỳýỵỷỹ',
    'd': 'đ',
  };
  var s = input.toLowerCase();
  groups.forEach((plain, accented) {
    for (final ch in accented.split('')) {
      s = s.replaceAll(ch, plain);
    }
  });
  return s;
}
